import Foundation

/**
 * Runs a command and captures its combined output and exit status.
 *
 * Thin wrapper around `Process` so the `tob` CLI can drive native binaries
 * (`chough`, `specsync`) and read their output without taking a dependency on
 * them as Swift packages.
 */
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
        var stdoutData = Data()
        var stderrData = Data()
        let dataQueue = DispatchQueue(label: "tob.shell.output")

        stdoutGroup.enter()
        DispatchQueue.global().async {
            let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            dataQueue.sync { stdoutData = data }
            stdoutGroup.leave()
        }
        stderrGroup.enter()
        DispatchQueue.global().async {
            let data = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            dataQueue.sync { stderrData = data }
            stderrGroup.leave()
        }

        if let timeout {
            let deadline = Date().addingTimeInterval(timeout)
            while process.isRunning && Date() < deadline {
                Thread.sleep(forTimeInterval: 0.02)
            }
            if process.isRunning {
                process.terminate()
                // Give the pipes a moment to drain so the read threads finish.
                if stdoutGroup.wait(timeout: .now() + 2) == .timedOut {
                    stdoutPipe.fileHandleForReading.closeFile()
                }
                if stderrGroup.wait(timeout: .now() + 2) == .timedOut {
                    stderrPipe.fileHandleForReading.closeFile()
                }
                throw ShellError.timedOut(executable: resolvedExecutable, seconds: timeout)
            }
        }

        process.waitUntilExit()
        stdoutGroup.wait()
        stderrGroup.wait()

        let output = String(data: stdoutData, encoding: .utf8) ?? ""
        let error = String(data: stderrData, encoding: .utf8) ?? ""

        return Result(
            exitCode: process.terminationStatus,
            standardOutput: output,
            standardError: error
        )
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
