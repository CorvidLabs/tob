import Foundation
#if os(Linux)
import Glibc
#endif

/**
 * Runs a command and captures its combined output and exit status.
 *
 * Thin wrapper around `Process` so the `tob` CLI can drive native binaries
 * (`chough`, `specsync`) and read their output without taking a dependency on
 * them as Swift packages.
 */
/// Bytes captured from one pipe. A class so the reader thread can store them
/// without capturing a mutable local, which Linux's Swift 6 mode rejects.
final class ShellPipeBytes: @unchecked Sendable {
    var bytes = Data()
}

public enum Shell {
    /// The result of running a command.
    public struct Result {
        public let exitCode: Int32
        public let standardOutput: String
        public let standardError: String
    }

    /// Resolve an executable name through PATH (so activated venvs are honored).
    public static func resolveExecutable(_ name: String) -> String? {
        resolveExecutableInPath(name)
    }

    /**
     * Run `executable` with `arguments`, optionally setting `currentDirectory`.
     *
     * The child's stdout and stderr are consumed **while the child runs**
     * (streaming reads on background queues), so a child that writes more than
     * the OS pipe buffer (~64 KB) cannot deadlock against a full pipe — the
     * measured hang behind `tob hc read` on large transcripts. Callers may pass
     * `timeout` (seconds) to bound the wait; on expiry the child is terminated
     * and `ShellError.timedOut` is thrown. With `timeout: nil` the call waits
     * for exit, as before.
     *
     * - Throws: `ShellError` if the process cannot be launched or exceeds `timeout`.
     */
    public static func run(
        _ executable: String,
        arguments: [String] = [],
        currentDirectory: URL? = nil,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        timeout: TimeInterval? = nil
    ) throws -> Result {
        let resolvedExecutable = resolveExecutableInPath(executable) ?? executable
        let process = Process()
        process.executableURL = URL(fileURLWithPath: resolvedExecutable)
        process.arguments = arguments
        if let currentDirectory {
            process.currentDirectoryURL = currentDirectory
        }
        process.environment = environment

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()

        // Consume both pipes concurrently with the wait so the child never
        // blocks on a full pipe buffer.
        let stdoutGroup = DispatchGroup()
        let stderrGroup = DispatchGroup()
        let stdoutBox = ShellPipeBytes()
        let stderrBox = ShellPipeBytes()
        let dataQueue = DispatchQueue(label: "tob.shell.output")

        stdoutGroup.enter()
        DispatchQueue.global().async {
            let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            dataQueue.sync { stdoutBox.bytes = data }
            stdoutGroup.leave()
        }
        stderrGroup.enter()
        DispatchQueue.global().async {
            let data = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            dataQueue.sync { stderrBox.bytes = data }
            stderrGroup.leave()
        }

        var exitCode: Int32 = 0
        if let timeout {
            // The bound is a watchdog kill, NOT an isRunning poll: Foundation's
            // isRunning polls waitpid(WNOHANG), which can REAP the child, and a
            // Foundation wait that runs after someone else reaped it never gets
            // the exit notification and parks forever (the exit wedge — the
            // same class as the comfyui drain-thread fix). The watchdog kills
            // the pid unconditionally at the bound — signalling a dead or
            // already-reaped pid is a harmless ESRCH — and this thread stays
            // the single owner of the child's reap (a raw blocking waitpid:
            // Foundation's waitUntilExit can miss the exit event entirely, see
            // ProcessReap.swift). The old code also never reaped the child it
            // terminated: the zombie held the pipe write-ends.
            let timedOut = ShellTimeoutFlag()
            let pid = process.processIdentifier
            let watchdog = DispatchWorkItem {
                timedOut.fire()
                _ = kill(pid, SIGTERM)
                DispatchQueue.global().asyncAfter(deadline: .now() + .seconds(5)) {
                    _ = kill(pid, SIGKILL)
                }
            }
            let boundNanoseconds = max(0, Int((timeout * 1_000_000_000).rounded()))
            DispatchQueue.global().asyncAfter(deadline: .now() + .nanoseconds(boundNanoseconds), execute: watchdog)

            // The raw reap is the single wait: it cannot miss the child's exit
            // and it reaps the child the watchdog terminated instead of leaving
            // a zombie. The backstop sits past the watchdog's own schedule
            // (SIGTERM at timeout, SIGKILL at timeout+5).
            let reap = reapChild(process, backstop: timeout + 10)
            watchdog.cancel()
            exitCode = reap.exitCode
            if timedOut.value {
                // Give the pipes a moment to drain so the read threads finish.
                if stdoutGroup.wait(timeout: .now() + 2) == .timedOut {
                    stdoutPipe.fileHandleForReading.closeFile()
                }
                if stderrGroup.wait(timeout: .now() + 2) == .timedOut {
                    stderrPipe.fileHandleForReading.closeFile()
                }
                throw ShellError.timedOut(executable: resolvedExecutable, seconds: timeout)
            }
        } else {
            // No timeout contract: the blocking raw reap waits as long as the
            // child lives, but it can never miss the exit the way a
            // waitUntilExit notification can — and it reaps, so no zombie is
            // left holding the pipe write-ends.
            exitCode = reapChild(process).exitCode
        }
        stdoutGroup.wait()
        stderrGroup.wait()

        let output = String(data: stdoutBox.bytes, encoding: .utf8) ?? ""
        let error = String(data: stderrBox.bytes, encoding: .utf8) ?? ""

        return Result(
            exitCode: exitCode,
            standardOutput: output,
            standardError: error
        )
    }
}

/// The watchdog bound flag for `Shell.run`: fired on the watchdog queue,
/// read by the caller after its single raw reap. Locked because two
/// threads touch it (Swift 6 strict concurrency).
final class ShellTimeoutFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var fired = false
    func fire() {
        lock.lock()
        fired = true
        lock.unlock()
    }
    var value: Bool {
        lock.lock()
        defer { lock.unlock() }
        return fired
    }
}

// MARK: - Signal forwarding for shell-out children

/// The child process the SIGTERM/SIGINT handlers forward to; 0 while none
/// runs. A plain word because the C signal handler reads and the runner
/// thread writes it; no locks are possible in a handler.
private nonisolated(unsafe) var forwardedChildPid: Int32 = 0

/// The first signum forwarded during the current run; 0 when none. The
/// handler records it so the caller can name the signal in its plain line
/// even when the child traps the signal and exits on its own.
private nonisolated(unsafe) var forwardedSignum: Int32 = 0

/// The C signal-handler body: forward to the child and record the signum
/// only when a child exists to receive it — a signal with no target was
/// never forwarded, so it must not be reported as one. Nothing else happens
/// here: printing or exiting would not be async-signal-safe.
private func shellSignalForwardHandler(_ signum: Int32) {
    if forwardedChildPid > 0 {
        if forwardedSignum == 0 {
            forwardedSignum = signum
        }
        kill(forwardedChildPid, signum)
    }
}

/// Saved signal actions, restored when the child exits. `signal(3)`'s
/// return value is a nil pointer for the default disposition, so the saved
/// state is captured with `sigaction` and reapplied as-is instead.
private nonisolated(unsafe) var savedSigtermAction = sigaction()
private nonisolated(unsafe) var savedSigintAction = sigaction()

private func saveSignalActions() {
    sigaction(SIGTERM, nil, &savedSigtermAction)
    sigaction(SIGINT, nil, &savedSigintAction)
}

private func restoreSignalActions() {
    sigaction(SIGTERM, &savedSigtermAction, nil)
    sigaction(SIGINT, &savedSigintAction, nil)
}

extension Shell {
    /// The result of `runForwardingSignals`: the finished child plus the
    /// first signum that was forwarded to it during the run (0 when none).
    public struct ForwardedRun: Sendable {
        public let process: Process
        public let forwardedSignum: Int32
    }

    /**
     * Run `executable` with `arguments`, forwarding SIGTERM and SIGINT to the
     * child while it runs, so a cancel that reaches the parent stops the
     * child (the generation) as well.
     *
     * The child inherits the parent's standard streams, so streaming output
     * is unchanged from a plain `Process`. The call blocks until the child
     * exits and returns it: a child killed by the default action of a
     * forwarded signal reports `terminationReason == .uncaughtSignal` with
     * the signum in `terminationStatus`; a child that traps the signal
     * exits on its own (conventionally 128 + signum) and is reported via
     * `forwardedSignum`. The conventional parent exit for a signalled run is
     * 128 + signum (130 for SIGINT, 143 for SIGTERM). A signal received
     * after the child has exited is not re-delivered.
     *
     * - Throws: if the process cannot be launched; the handlers are restored
     *   on every exit path.
     */
    @discardableResult
    public static func runForwardingSignals(executable: String, arguments: [String]) throws -> ForwardedRun {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        forwardedChildPid = 0
        forwardedSignum = 0
        saveSignalActions()
        signal(SIGTERM, shellSignalForwardHandler)
        signal(SIGINT, shellSignalForwardHandler)
        do {
#if os(Linux)
            // Dispatch worker threads block most signals, and Foundation's
            // posix_spawn hands that mask to the child, so a forwarded
            // SIGTERM or SIGINT stays pending. Unblock both for the spawn,
            // then put the old mask back. The child keeps the unblocked mask.
            var unblock = sigset_t()
            var savedMask = sigset_t()
            sigemptyset(&unblock)
            sigaddset(&unblock, SIGTERM)
            sigaddset(&unblock, SIGINT)
            pthread_sigmask(SIG_UNBLOCK, &unblock, &savedMask)
            defer { pthread_sigmask(SIG_SETMASK, &savedMask, nil) }
#endif
            try process.run()
            // The pid only exists after run(); a signal in that gap has no
            // target and is dropped (the caller can send it again).
            forwardedChildPid = process.processIdentifier
        } catch {
            forwardedChildPid = 0
            restoreSignalActions()
            throw error
        }
        process.waitUntilExit()
        // Quiesce the handler before reading or resetting the globals: clear
        // the target, restore the previous dispositions, and only then read
        // the signum the handler may have written.
        forwardedChildPid = 0
        restoreSignalActions()
        let signum = forwardedSignum
        forwardedSignum = 0
        return ForwardedRun(process: process, forwardedSignum: signum)
    }

    /// The conventional name of a signal number, for plain failure lines.
    public static func signalName(_ signum: Int32) -> String {
        switch signum {
        case SIGINT: return "SIGINT"
        case SIGTERM: return "SIGTERM"
        default: return "signal \(signum)"
        }
    }
}

// MARK: - Signal watch (REQ-core-34)

/// The first signum the watch recorded since arming; 0 when no signal arrived. A plain word
/// because the C handler writes it and other threads read it; no locks are possible in a handler.
private nonisolated(unsafe) var signalWatchSignum: Int32 = 0

/// The child pid the watch handler forwards signals to; 0 when none is registered.
private nonisolated(unsafe) var signalWatchChildPid: Int32 = 0

/// The dispositions saved when the watch armed, restored on disarm (`signal(3)`'s return value
/// is a nil pointer for the default disposition, so the saved state comes from `sigaction`).
private nonisolated(unsafe) var signalWatchSavedTerm = sigaction()
private nonisolated(unsafe) var signalWatchSavedInt = sigaction()

/// The C handler body: record the first signum (a later signal does not overwrite it) and
/// signal the registered child; nothing else — printing or exiting would not be
/// async-signal-safe.
private func signalWatchHandler(_ signum: Int32) {
    if signalWatchSignum == 0 {
        signalWatchSignum = signum
    }
    if signalWatchChildPid > 0 {
        kill(signalWatchChildPid, signum)
    }
}

/// A signal-watch: while armed, SIGTERM and SIGINT are recorded (first one wins) and forwarded
/// to a registered child pid, so a command that is waiting on a child can both notice the cancel
/// and make sure the child (the work) stops as well.
///
/// The dispositions are process-wide, so only one watch can be armed at a time; the commands
/// that use it arm it for one run and disarm it on every exit path. Disarming restores the
/// saved dispositions and forgets the recorded signum, so a later run starts clean.
public struct SignalWatch {
    /// The handle to an armed watch. A plain marker: the watch's state is process-wide.
    public struct Token: @unchecked Sendable {
        init() {}
    }

    /// Arm the watch and return its token. The previous SIGTERM/SIGINT dispositions are saved
    /// and are restored by `Token.disarm()`.
    public static func arm() -> Token {
        signalWatchSignum = 0
        signalWatchChildPid = 0
        sigaction(SIGTERM, nil, &signalWatchSavedTerm)
        sigaction(SIGINT, nil, &signalWatchSavedInt)
        signal(SIGTERM, signalWatchHandler)
        signal(SIGINT, signalWatchHandler)
        return Token()
    }
}

extension SignalWatch {
    /// The 128+signum exit code to propagate when a signalled child's exit status is caused by
    /// the watch's signal: the child's own 128+signum mapping, or the raw signum, when the signal
    /// landed in the child's startup window, before the child could map it (Foundation reports an
    /// uncaught signal with the raw signum as the status). Nil when the status is unrelated to
    /// the signal (or no signal was recorded), so callers keep their own failure handling.
    public static func exitCodeForSignalledChild(status: Int32, signum: Int32) -> Int32? {
        guard signum != 0 else { return nil }
        if status == 128 + signum || status == signum {
            return 128 + signum
        }
        return nil
    }
}

extension SignalWatch.Token {
    /// The first signum received since arming (2 = SIGINT, 15 = SIGTERM), 0 when none. Readable
    /// from any thread; the 128-plus-signum exit convention (130/143) applies to a signalled run.
    public func current() -> Int32 {
        signalWatchSignum
    }

    /// Register the child pid the handler also signals while the watch is armed, or pass nil to
    /// clear it (e.g. when the child has exited).
    public func forward(to pid: Int32?) {
        signalWatchChildPid = pid ?? 0
    }

    /// Disarm the watch: stop forwarding, restore the saved dispositions, and forget the
    /// recorded signum. The process is left exactly as it was before arming.
    public func disarm() {
        signalWatchChildPid = 0
        sigaction(SIGTERM, &signalWatchSavedTerm, nil)
        sigaction(SIGINT, &signalWatchSavedInt, nil)
        signalWatchSignum = 0
    }
}

/// Resolve an executable name through PATH (so activated venvs are honored).
private func resolveExecutableInPath(_ name: String) -> String? {
    guard let pathEnv = ProcessInfo.processInfo.environment["PATH"] else { return nil }
    for dir in pathEnv.components(separatedBy: ":") where !dir.isEmpty {
        let candidate = URL(fileURLWithPath: dir).appendingPathComponent(name).path
        if FileManager.default.isExecutableFile(atPath: candidate) { return candidate }
    }
    return nil
}

public enum ShellError: Error, CustomStringConvertible {
    case notFound(String)
    case launchFailed(String, Error)
    case timedOut(executable: String, seconds: TimeInterval)

    public var description: String {
        switch self {
        case .notFound(let path): return "shell: executable not found at \(path)"
        case .launchFailed(let path, let error): return "shell: failed to launch \(path): \(error)"
        case .timedOut(let executable, let seconds):
            return String(format: "shell: \(executable) exceeded its %.0f s timeout and was terminated", seconds)
        }
    }
}
