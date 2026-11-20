import Foundation

/**
 * Thin client for the native CorvidLabs `hc` (Herdr Core) binary.
 *
 * `hc` runs programs and coding agents in terminals that stay alive
 * (`/Users/tob/.local/bin/hc). Rather than depending on it as a Swift
 * package, the `tob` CLI shells out to it and forwards its output and exit
 * code unchanged.
 */
public struct HcClient {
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
        try Shell.run(executable, arguments: arguments)
    }
}
