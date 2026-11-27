import Foundation

/**
 * Thin client for the native CorvidLabs `hc` (Herdr Core) binary.
 *
 * `hc` runs programs and coding agents in terminals that stay alive
 * (`/Users/tob/.local/bin/hc). Rather than depending on it as a Swift
 * package, the `tob` CLI shells out to it and forwards its output and exit
 * code unchanged.
 */
public struct HcClient: @unchecked Sendable {
    public let executable: String

    public init(executable: String) {
        self.executable = executable
    }

    /**
     * Run `hc <arguments>` and return the shell result.
     *
     * - Throws: `ShellError` if the binary can't be launched.
     */
    public func run(_ arguments: [String]) throws -> Shell.Result {
        try run(arguments, environment: ProcessInfo.processInfo.environment)
    }

    /**
     * Run `hc <arguments>` with the working directory and environment (and an
     * optional timeout) of this call.
     *
     * - Throws: `ShellError` if the binary can't be launched.
     */
    public func run(
        _ arguments: [String],
        cwd: URL? = nil,
        environment: [String: String]? = nil,
        timeout: TimeInterval? = nil
    ) throws -> Shell.Result {
        try Shell.run(executable, arguments: arguments, currentDirectory: cwd, environment: environment ?? ProcessInfo.processInfo.environment, timeout: timeout)
    }
}
