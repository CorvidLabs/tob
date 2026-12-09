import Foundation
#if canImport(Darwin)
import Darwin
#endif

/**
 Daemon auto-start (REQ-core-54): the handle one command uses to make sure the
 daemon is running before it asks it for anything — probe the daemon-rune
 socket, and when the daemon is absent start `tob daemon run` and wait (with
 a bound) for the socket to appear. Idempotent: a daemon that is already
 running is left alone, and a second start is a no-op, not an error. The
 daemon's own lock (`daemon.lock`, PID-checked) is the final guard against
 duplicate daemons: a second `tob daemon run` that loses the lock race exits
 0 as a no-op instead of failing.
 */
public struct DaemonHandle: Sendable {
    /// The daemon-rune socket the daemon serves (the same path the daemon
    /// binds: the conductor probes the daemon-configured path, never a
    /// process-local one).
    public let socketURL: URL
    /// The environment the daemon inherits.
    public let env: [String: String]
    /// The daemon's executable (the `tob` binary in production; injectable
    /// for tests).
    public let binaryURL: URL
    /// The arguments that start the daemon.
    public let arguments: [String]
    /// The daemon log the started daemon's stdout/stderr are appended to (so
    /// the child never blocks on a pipe the caller must drain).
    public let logURL: URL?
    /// The bound on waiting for the socket to appear after the start (default
    /// 10 s).
    public let waitSeconds: TimeInterval

    public init(
        socketURL: URL,
        env: [String: String] = ProcessInfo.processInfo.environment,
        binaryURL: URL? = nil,
        arguments: [String] = ["daemon", "run"],
        logURL: URL? = nil,
        waitSeconds: TimeInterval = 10
    ) {
        self.socketURL = socketURL
        self.env = env
        self.binaryURL = binaryURL ?? (Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0]))
        self.arguments = arguments
        self.logURL = logURL
        self.waitSeconds = waitSeconds
    }

    /// Whether the daemon is serving the socket right now (a bounded connect
    /// probe; never hangs past the probe deadline).
    public func isRunning() -> Bool {
        DaemonRuneTransport.isAvailable(socketURL: socketURL)
    }

    /// Ensure the daemon is running: probe the socket, and when absent start
    /// `tob daemon run` (detached, with output to the daemon log) and wait —
    /// bounded — for the socket to appear. Returns true when the daemon is
    /// serving by the time the call returns (it was already running, or it
    /// came up); false when it never came up (it exited early or the bound
    /// elapsed) — the caller degrades to its daemon-absent answer instead of
    /// hanging.
    @discardableResult
    public func ensureRunning() -> Bool {
        if isRunning() { return true }
        let process = Process()
        process.executableURL = binaryURL
        process.arguments = arguments
        var childEnv = env
        // The daemon it starts must outlive this command and not take the
        // caller's terminal SIGHUP: the daemon checks TOB_DAEMON_DETACH.
        childEnv["TOB_DAEMON_DETACH"] = "1"
        process.environment = childEnv
        // The child's output goes to the daemon log so it never blocks on a
        // pipe the caller would have to drain; if the log cannot be opened
        // the child simply inherits the caller's stdout/stderr.
        if let logURL, let logHandle = try? FileHandle(forWritingTo: logURL) {
            process.standardOutput = logHandle
            process.standardError = logHandle
        }
        do {
            try process.run()
        } catch {
            return false
        }
        let deadline = Date().addingTimeInterval(waitSeconds)
        while Date() < deadline {
            if isRunning() { return true }
            // The daemon exited early (a config refusal): the socket will
            // never appear, so stop waiting for the bound to burn.
            if !process.isRunning { break }
            Thread.sleep(forTimeInterval: 0.1)
        }
        return isRunning()
    }
}
