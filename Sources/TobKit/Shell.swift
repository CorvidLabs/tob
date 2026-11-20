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

    /**
     * Run `executable` with `arguments`, optionally setting `currentDirectory`.
     *
     * - Throws: `ShellError` if the process cannot be launched.
     */
    public static func run(
        _ executable: String,
        arguments: [String] = [],
        currentDirectory: URL? = nil,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws -> Result {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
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
        process.waitUntilExit()

        let output = String(data: stdoutPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let error = String(data: stderrPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

        return Result(
            exitCode: process.terminationStatus,
            standardOutput: output,
            standardError: error
        )
    }
}

public enum ShellError: Error, CustomStringConvertible {
    case notFound(String)
    case launchFailed(String, Error)

    public var description: String {
        switch self {
        case .notFound(let path): return "shell: executable not found at \(path)"
        case .launchFailed(let path, let error): return "shell: failed to launch \(path): \(error)"
        }
    }
}
