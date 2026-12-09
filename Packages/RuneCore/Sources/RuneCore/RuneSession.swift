import Foundation

// MARK: - RuneSession

/**
 * Swift port of the rune session core (`Rune::Session::Supervisor` and its
 * store): one named session's child process, its transcript, its pending send
 * and the send-and-settle decision.
 *
 * Stage 3 of the rune Swift port: the session layer that spawns the PTY child,
 * tracks its output through the ported parsers, settles a send on quiet /
 * prompt / regex / child-exit, and exposes the screen state the renderer
 * maintains.
 *
 * The supervisor is single-threaded by design (one poll loop that pumps the
 * pty and resolves at most one pending send per tick); this port keeps that
 * shape — the state below belongs to the thread driving the session and the
 * pending send is handed the facts each tick.
 */
public final class RuneSession: @unchecked Sendable {

    // MARK: - Supervisor constants

    public static let pollInterval: Double = 0.05
    public static let readChunkBytes: Int = 4096
    public static let defaultRows: Int = 40
    public static let defaultColumns: Int = 120
    public static let maxRows: Int = 300
    public static let maxColumns: Int = 1000
    public static let defaultSettleMs: Int = 800
    public static let submitDelay: Double = 0.25
    public static let defaultTimeoutMs: Int = 120_000
    public static let echoGraceSeconds: Double = 0.5
    public static let regexMatchTimeout: Double = 0.25
    public static let maxLogBytes: Int = 32 * 1024 * 1024
    public static let hardLogCeilingBytes: Int = 64 * 1024 * 1024
    public static let attachBacklogBytes: Int = 64 * 1024
    public static let exitSupervisorCrashed: Int = 70

    /// The SIGTERM→SIGKILL grace of the bounded stop, and the bounded reap
    /// window of it: a stop never blocks in waitpid — it signals the child's
    /// process group and reaps under a bound — because the blocking wait4 the
    /// master-close-only teardown used parked forever when the child survived
    /// the master close.
    private static let stopGraceSeconds: Double = 0.2
    private static let stopReapTimeoutSeconds: Double = 2.0

    // MARK: - Session identity

    public let name: String
    public let command: [String]
    /// The directory the session's PTY child runs in. `nil` inherits the
    /// launching process's cwd; the harness sets it from the caller's spawn cwd,
    /// and the child chdirs before exec — so a rune seat launches in the
    /// checkout it was given (one checkout per issue) rather than the
    /// conductor's cwd.
    public let cwd: URL?
    /// The session tag this session's PTY child carries as `TOB_SESSION_TAG`:
    /// the run-scoped identity of the session the spawn made, handed to the
    /// child env so it outlives the owning process (the conductor that spawned
    /// the session tears the session down before it exits; the tag is the
    /// identity a later stop step asserts gone — the rune backend is
    /// process-local, so only a tag can carry the run's identity past the owner).
    public let sessionTag: String?

    // MARK: - Session state

    public private(set) var transcriptText: String = ""
    public private(set) var transcriptBytes: Int = 0
    public private(set) var childFinished: Bool = false
    public private(set) var promptDetected: Bool = false
    public private(set) var exitCode: Int32?
    public private(set) var timedOut = false
    public private(set) var abortError: Error?

    private var master: Int32 = -1
    private var childPid: Int32 = -1
    private var decoder = RuneUTF8StreamDecoder()
    private var rawTranscript = ""
    private var cleanTranscript = ""
    private var lastOutputAt: Double?
    private var pending: RunePendingSend?
    private var submitAt: Double?
    private var pendingText: Bool = false
    private var stopping = false
    private var started = false
    private var startedAt: Double = 0

    // MARK: - Init

    public init(name: String, command: [String], cwd: URL? = nil, sessionTag: String? = nil) {
        self.name = name
        self.command = command
        self.cwd = cwd
        self.sessionTag = sessionTag
    }

    // MARK: - Lifecycle

    /**
     * Spawn the session's PTY child and record it as running. Returns a
     * `RuneResult`; a launch that never happened is a failure, not a success with
     * fields to check.
     */
    public func start() -> RuneResult {
        guard !started else { return .failure("Session already started.") }
        guard !command.isEmpty else { return .failure("No command specified. Usage: rune session start [--name=NAME] -- <command...>") }

        // Build the exec target in the parent: the child after fork must not
        // allocate (async-signal-safety) and must not touch the parent's own
        // environment.
        var additions: [String] = []
        if let tag = sessionTag, !tag.isEmpty {
            additions.append("TOB_SESSION_TAG=\(tag)")
        }
        let prepared = RuneExecArgv.prepare(path: command[0], tokens: command, envp: RuneExecArgv.childEnvp(additions: additions))
        var master: Int32 = -1
        var slave: Int32 = -1
        let pid = forkpty(&master, &slave, nil, nil)
        if pid == 0 {
            _ = setsid()
            if let cwd = cwd {
                var chdirSucceeded = false
                cwd.path.withCString { pointer in
                    chdirSucceeded = chdir(pointer) == 0
                }
                if !chdirSucceeded { _ = _exit(127) }
            }
            _ = ioctl(slave, 0x540E, 0)
            _ = dup2(slave, 0)
            _ = dup2(slave, 1)
            _ = dup2(slave, 2)
            _ = close(master)
            RuneExecArgv.execPrepared(prepared)
        }

        started = true
        self.startedAt = ProcessInfo.processInfo.systemUptime
        self.master = master
        self.childPid = pid
        return .success([
            "action": "start",
            "name": name,
            "command": command,
            "child_pid": Int(pid),
            "state": "running",
        ])
    }

    private func waitForChild() -> Int32? {
        var status: Int32 = 0
        let rc = waitpid(childPid, &status, 0)
        if rc < 0 { return nil }
        let signaled = (status & 0x7F) != 0
        if signaled { return Int32(128 + Int((status >> 8) & 0x7F)) }
        return Int32((status >> 8) & 0xFF)
    }

    private func closeMaster() {
        if master >= 0 { _ = close(master); master = -1 }
    }

    private func monotonicNow() -> Double { ProcessInfo.processInfo.systemUptime }

    private func transcriptByteCount(of text: String) -> Int { text.utf8.count }

    // MARK: - Run to completion (the runner-shaped entry point)

    /**
     * Spawn and run to completion: pump the pty until the child exits or the
     * timeout, then reap and report.
     */
    public func run() -> RuneResult {
        let launch = start()
        if launch.status == .error { return launch }

        let deadline = monotonicNow() + (Double(Self.defaultTimeoutMs) / 1000.0)
        var timedOut = false
        var rawOutput = ""
        while !childFinished && !timedOut && abortError == nil {
            let remaining = deadline - monotonicNow()
            if remaining <= 0 { timedOut = true; break }
            var pfd = pollfd()
            pfd.fd = master
            pfd.events = 1
            let rc = poll(&pfd, 1, Int32((Swift.min(remaining, 0.2) * 1000).rounded()))
            if rc < 0 { break }
            if rc > 0 {
                var buf: [UInt8] = Array(repeating: 0, count: Self.readChunkBytes)
                let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, Self.readChunkBytes) }
                if n <= 0 { break }
                let chunk = Data(bytes: buf[0..<Int(n)])
                let decoded = decoder.decode(chunk)
                if !decoded.isEmpty {
                    rawOutput += decoded
                    let clean = RuneTextSanitizer.stripANSI(from: decoded)
                    cleanTranscript += clean
                    transcriptText = rawOutput
                    transcriptBytes = transcriptByteCount(of: rawOutput)
                    lastOutputAt = monotonicNow()
                    promptDetected = RunePromptScanner.promptAtEnd(cleanTranscript)
                }
            }
        }

        if abortError == nil && timedOut {
            _ = kill(childPid, SIGKILL)
            _ = waitForChild()
            self.timedOut = true
            self.exitCode = 124
        } else if abortError == nil && !childFinished {
            let code = waitForChild()
            if let code { self.exitCode = code }
        }

        childFinished = true
        closeMaster()
        return .success([
            "command": command,
            "exit_code": Int(self.exitCode ?? 0),
            "clean_output": RuneTextSanitizer.stripANSI(from: rawOutput),
            "raw_output": rawOutput,
            "prompt_detected": promptDetected,
            "duration_ms": Int((monotonicNow() - startedAt) * 1000),
        ])
    }

    // MARK: - Send and settle

    /**
     * Send text to the session's child and settle the send: the reply reports
     * whether the child answered, matched a pattern, or the wait timed out.
     *
     * `Enter` is a carriage return written as its own delayed write; the
     * terminator is never settled before the CR, and a bare CR can be sent with
     * `noNewline`.
     */
    public func send(
        text: String,
        settleMs: Int? = nil,
        timeoutMs: Int? = nil,
        waitForRegex: String? = nil,
        noWait: Bool = false,
        noNewline: Bool = false
    ) -> RuneResult {
        guard started else { return .failure("Session has not been started.") }
        if childFinished { return .failure("session child has exited") }
        if pending != nil { return .failure("a send is already in flight on this session") }
        if pendingText { return .failure("previous input is still being delivered to the child") }

        let effectiveSettleMs = settleMs ?? Self.defaultSettleMs
        let effectiveTimeoutMs = timeoutMs ?? Self.defaultTimeoutMs
        let regex = Self.compileRegex(waitForRegex)
        if waitForRegex != nil && regex == nil { return .failure("Invalid --wait-for-regex value.") }

        let now = monotonicNow()
        let cursor = transcriptText.count
        let busyAtSend = childStillTalking(settleMs: effectiveSettleMs, now: now)
        pending = RunePendingSend(
            cursor: cursor,
            echo: text,
            now: now,
            settleMs: effectiveSettleMs,
            timeoutMs: effectiveTimeoutMs,
            regex: regex,
            busyAtSend: busyAtSend
        )

        writeToMaster(text)
        if noNewline {
            pendingText = false
        } else {
            pendingText = true
            submitAt = monotonicNow() + Self.submitDelay
        }

        if noWait {
            pending = nil
            return .success([
                "sent": true,
                "waited": false,
                "cursor": transcriptText.count,
                "busy_at_send": busyAtSend,
            ])
        }

        var submitted = !noNewline
        let deadline = monotonicNow() + (Double(effectiveTimeoutMs) / 1000.0)
        var outcome: RuneSendOutcome? = nil
        var deliveredSubmitThisTick = false
        while outcome == nil {
            let now = monotonicNow()
            if submitted, pendingText, let when = submitAt, now >= when {
                submitAt = nil
                writeToMaster("\r")
                pendingText = false
                submitted = true
                deliveredSubmitThisTick = true
            }
            var freshText = ""
            if !childFinished, monotonicNow() < deadline {
                var pfd = pollfd()
                pfd.fd = master
                pfd.events = 1
                let rc = poll(&pfd, 1, Int32((Swift.min(deadline - monotonicNow(), 0.2) * 1000).rounded()))
                if rc > 0 {
                    var buf: [UInt8] = Array(repeating: 0, count: Self.readChunkBytes)
                    let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, Self.readChunkBytes) }
                    if n > 0 {
                        let chunk = Data(bytes: buf[0..<Int(n)])
                        let decoded = decoder.decode(chunk)
                        freshText = decoded
                        if !decoded.isEmpty {
                            rawTranscript += decoded
                            let clean = RuneTextSanitizer.stripANSI(from: decoded)
                            cleanTranscript += clean
                            transcriptText = rawTranscript
                            transcriptBytes = transcriptByteCount(of: rawTranscript)
                            lastOutputAt = monotonicNow()
                            promptDetected = RunePromptScanner.promptAtEnd(cleanTranscript)
                        }
                    } else if n <= 0 {
                        // The child closed the pty end without exec'ing (a refused
                        // chdir, a failed exec): the session is finished, so the
                        // in-flight send settles on the child exit - honestly
                        // failing the launch - rather than waiting on a child that
                        // is already gone.
                        let code = waitForChild()
                        childFinished = true
                        if let code { exitCode = code }
                    }
                }
            }
            // absorb every tick, including empty ones: the echo grace expiry is
            // itself a decision that has to be reached on quiet ticks, and a send
            // whose child went silent still reaches it there.
            if let activePending = pending { _ = activePending.absorb(fresh: freshText, now: monotonicNow()) }
            // While the terminator is still owed this tick's answer is not allowed
            // to settle or regex-match: the tick the CR goes out must not hand the
            // caller the pre-send screen.
            if !deliveredSubmitThisTick {
                outcome = pending?.outcome(now: monotonicNow(), childFinished: childFinished, submitted: submitted, lastOutputAt: lastOutputAt)
            }
            deliveredSubmitThisTick = false
        }

        let finalOutcome = outcome!
        let busyAtSendFinal = pending?.busyAtSend ?? busyAtSend
        pending = nil

        var reply: [String: Any] = [
            "sent": true,
            "waited": true,
            "output": sliceFromCursor(from: cursor),
            "cursor": transcriptText.count,
            "prompt_detected": promptDetected,
            "busy_at_send": busyAtSendFinal,
        ]
        reply["settled"] = finalOutcome.settled
        reply["matched"] = finalOutcome.matched
        reply["timed_out"] = finalOutcome.timedOut
        reply["child_exited"] = finalOutcome.childExited
        reply["regex_timed_out"] = finalOutcome.regexTimedOut
        return .success(reply)
    }

    private func writeToMaster(_ data: String) {
        if data.isEmpty { return }
        var buf = [UInt8](Data(data.utf8))
        let count = buf.count
        _ = buf.withUnsafeMutableBufferPointer { write(master, $0.baseAddress!, count) }
    }

    private func sliceFromCursor(from cursor: Int) -> String {
        let chars = Array(rawTranscript)
        guard cursor < chars.count else { return "" }
        var out = ""
        out.reserveCapacity(chars.count - cursor)
        for character in chars.dropFirst(cursor) { out.append(character) }
        return out
    }

    private func childStillTalking(settleMs: Int, now: Double) -> Bool {
        guard let lastOutputAt else { return false }
        return (now - lastOutputAt) < (Double(settleMs) / 1000.0)
    }

    private static func compileRegex(_ source: String?) -> NSRegularExpression? {
        guard let source, !source.isEmpty else { return nil }
        return try? NSRegularExpression(pattern: source)
    }

    // MARK: - Read access

    /// How long since the child last produced output, in milliseconds. `nil`
    /// before the first output.
    public var idleMs: Int? {
        guard let lastOutputAt else { return nil }
        return Int((monotonicNow() - lastOutputAt) * 1000.0.rounded())
    }

    /**
     * Pump the PTY once, non-blocking: read whatever bytes are ready into the
     * transcript and update the session's own state (lastOutputAt, prompt
     * detection), exactly as the send loop would. Returns whether bytes
     * arrived. Between `start()` and the first `send()` nothing else reads the
     * PTY, so a caller waiting for a booting runtime to go quiet pumps here —
     * without this the boot window's output is invisible and idleMs stays nil
     * (qwen4 review of the 2026-12-06 bench change).
     */
    @discardableResult
    public func pump() -> Bool {
        guard started, !childFinished, !stopping, master >= 0 else { return false }
        var pfd = pollfd()
        pfd.fd = master
        pfd.events = 1
        let rc = poll(&pfd, 1, 0)
        guard rc > 0 else { return false }
        var buf: [UInt8] = Array(repeating: 0, count: Self.readChunkBytes)
        let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, Self.readChunkBytes) }
        guard n > 0 else { return false }
        let chunk = Data(bytes: buf[0..<Int(n)])
        let decoded = decoder.decode(chunk)
        if !decoded.isEmpty {
            rawTranscript += decoded
            let clean = RuneTextSanitizer.stripANSI(from: decoded)
            cleanTranscript += clean
            transcriptText = rawTranscript
            transcriptBytes = transcriptByteCount(of: rawTranscript)
            lastOutputAt = monotonicNow()
            promptDetected = RunePromptScanner.promptAtEnd(cleanTranscript)
        }
        return !decoded.isEmpty
    }

    /// Whether the child was still talking when the in-flight send landed, and
    /// is therefore within the settle window now.
    public var childBusy: Bool? {
        guard let idleMs = idleMs else { return nil }
        return idleMs < Self.defaultSettleMs
    }

    /// The screen the renderer maintains for the transcript so far.
    public func screen(rows: Int? = nil, columns: Int? = nil) -> String {
        RuneScreenRenderer.render(transcriptText, rows: rows, columns: columns)
    }

    // MARK: - Harness seam: conductor teardown

    /// Stop the session's child (the harness seam the conductor-facing backend
    /// drives): bounded teardown — signal the child's process group (SIGTERM, a
    /// short grace, SIGKILL), reap it with a bound, and close the PTY master — so
    /// a backend cleanup never leaks a wedged PTY child and never parks a
    /// conductor thread on a child that will not die. Idempotent for an
    /// already-finished session.
    public func stop() {
        stopping = true
        if childFinished { return }
        if master >= 0 { _ = close(master); master = -1 }
        _ = stopChildAndReap()
        childFinished = true
    }

    /// Bounded teardown reap: signal the child's process group first (the child
    /// was setsid'd at exec, so the group is its own pid), wait the short grace,
    /// SIGKILL the group, then reap with a bound — waitpid polled with a
    /// non-blocking flag under a deadline, in small sleeps. The blocking wait4
    /// the master-close-only teardown used does not return when the child
    /// survives the master close, which is what hung the runner's xctest
    /// process mid-suite; the stop now bounds its reap instead of parking.
    private func stopChildAndReap() -> Int32? {
        if childPid > 0 { _ = kill(-childPid, SIGTERM) }
        Thread.sleep(forTimeInterval: Self.stopGraceSeconds)
        if childPid > 0 { _ = kill(-childPid, SIGKILL) }
        var status: Int32 = 0
        let deadline = monotonicNow() + Self.stopReapTimeoutSeconds
        var reaped = false
        while !reaped {
            let rc = waitpid(childPid, &status, 1) // WNOHANG
            if rc == childPid { reaped = true; break }
            if rc < 0 { break }
            if monotonicNow() >= deadline { break }
            Thread.sleep(forTimeInterval: 0.005)
        }
        guard reaped else { return nil }
        let signaled = (status & 0x7F) != 0
        if signaled { return Int32(128 + Int((status >> 8) & 0x7F)) }
        return Int32((status >> 8) & 0xFF)
    }

    // MARK: - Helpers
}
