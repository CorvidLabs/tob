import Foundation

/**
 * Thin client for the native `specsync` binary.
 *
 * `specsync` is installed at `/opt/homebrew/bin/specsync`. The `tob` CLI shells
 * out to it and forwards its output and exit code unchanged.
 */
public struct SpecSyncClient {
    public let executable: String
    public let root: URL

    public init(executable: String, root: URL) {
        self.executable = executable
        self.root = root
    }

    /**
     * Run `specsync <arguments>` with the working directory set to `root`.
     *
     * - Returns: The shell result (exit code, stdout, stderr).
     * - Throws: `ShellError` if the binary can't be launched.
     */
    public func run(_ arguments: [String]) throws -> Shell.Result {
        try Shell.run(executable, arguments: arguments, currentDirectory: root)
    }

    /// Run `specsync check` in the root project.
    public func check() throws -> Shell.Result {
        try run(["check"])
    }

    /// Run `specsync status` in the root project.
    public func status() throws -> Shell.Result {
        try run(["status"])
    }
}
