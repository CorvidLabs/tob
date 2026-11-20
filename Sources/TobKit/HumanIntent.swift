import Foundation

/**
 * Client for Human Intent (HI) markdown criterion files.
 *
 * HI lives as markdown files in `hi/` directories across projects (e.g.
 * `AppState/hi/`, `augur/hi/`, `CorvidLabs/chough/hi/`). Each file is a
 * criterion with a permanent ID. The `tob` CLI reads and writes these directly
 * as plain markdown — HI is not a Swift package, it's a file convention.
 */
public struct HumanIntentClient {
    /// The directory containing HI markdown files.
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /**
     * List all `.md` criterion files in the HI directory, sorted by name.
     *
     * - Returns: File URLs, or an empty array if the directory doesn't exist.
     */
    public func listCriteria() -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var files: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "md" {
            files.append(url)
        }
        return files.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /**
     * Read the contents of a criterion file by name (e.g. "gate.md").
     *
     * - Returns: File contents, or nil if not found.
     */
    public func read(named fileName: String) -> String? {
        let url = directory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /**
     * Write (create or overwrite) a criterion file.
     *
     * - Throws: Cocoa error if the write fails.
     */
    public func write(named fileName: String, content: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(fileName)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
}
