import Foundation

/**
 * Thin client for the native CorvidLabs `chough` binary.
 *
 * `chough` is a Rust binary installed at `~/.local/bin/chough`. Rather than
 * depending on it as a Swift package, the `tob` CLI shells out to it and
 * forwards its output and exit code unchanged.
 */
public struct ChoughClient {
    public let executable: String
    public let root: URL

    public init(executable: String, root: URL) {
        self.executable = executable
        self.root = root
    }

    /**
     * Run `chough <arguments>` with the working directory set to `root`.
     *
     * - Returns: The shell result (exit code, stdout, stderr).
     * - Throws: `ShellError` if the binary can't be launched.
     */
    public func run(_ arguments: [String]) throws -> Shell.Result {
        try Shell.run(executable, arguments: arguments, currentDirectory: root)
    }

    /// Run `chough status` in the root project and return its JSON output.
    public func status() throws -> Shell.Result {
        try run(["status"])
    }

    /// Run `chough next` in the root project.
    public func next() throws -> Shell.Result {
        try run(["next"])
    }
}
