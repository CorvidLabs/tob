import Foundation

/**
 * Client for the Obsidian vault at `~/Private/notes`.
 *
 * Notes are plain markdown files in the vault. The `tob` CLI can list, read,
 * and append/create notes so Tob's personal knowledge base stays wired into
 * the local tooling.
 */
public struct ObsidianClient {
    /// The vault root directory.
    public let vault: URL

    public init(vault: URL) {
        self.vault = vault
    }

    /**
     * List all markdown notes in the vault, recursively, sorted by path.
     *
     * - Returns: File URLs, or an empty array if the vault doesn't exist.
     */
    public func listNotes() -> [URL] {
        guard FileManager.default.fileExists(atPath: vault.path) else { return [] }
        guard let enumerator = FileManager.default.enumerator(
            at: vault,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var files: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "md" {
            files.append(url)
        }
        return files.sorted { $0.path < $1.path }
    }

    /**
     * Read a note by its path relative to the vault root (e.g. "README.md").
     *
     * - Returns: File contents, or nil if not found.
     */
    public func read(relativePath: String) -> String? {
        let url = vault.appendingPathComponent(relativePath)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /**
     * Search the vault for notes whose contents contain `query` (case-insensitive).
     *
     * - Returns: Matching notes with a short snippet around the first hit, sorted by path.
     */
    public func search(containing query: String) -> [(url: URL, snippet: String)] {
        guard FileManager.default.fileExists(atPath: vault.path) else { return [] }
        guard let enumerator = FileManager.default.enumerator(
            at: vault,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        let lowerQuery = query.lowercased()
        var results: [(url: URL, snippet: String)] = []

        for case let url as URL in enumerator where url.pathExtension == "md" {
            guard let contents = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let lowerContents = contents.lowercased()
            guard let firstIdx = lowerContents.range(of: lowerQuery)?.lowerBound else { continue }
            let start = lowerContents.index(firstIdx, offsetBy: -60, limitedBy: lowerContents.startIndex) ?? lowerContents.startIndex
            let end = lowerContents.index(firstIdx, offsetBy: query.count + 60, limitedBy: lowerContents.endIndex) ?? lowerContents.endIndex
            let snippet = contents[start..<end]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\n", with: " ")
            results.append((url, snippet))
        }

        return results.sorted { $0.url.path < $1.url.path }
    }

    /**
     * Append a timestamped entry to a note, creating it if needed.
     *
     * - Throws: Cocoa error if the write fails.
     */
    public func appendEntry(relativePath: String, title: String, body: String) throws {
        let url = vault.appendingPathComponent(relativePath)
        if let parent = url.deletingLastPathComponent() as URL? {
            try? FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        }

        let timestamp = ISO8601DateFormatter().string(from: Date())
        let entry = "\n---\n### \(title)\n_\(timestamp)_\n\n\(body)\n"

        if FileManager.default.fileExists(atPath: url.path),
           let existing = try? String(contentsOf: url, encoding: .utf8) {
            try (existing + entry).write(to: url, atomically: true, encoding: .utf8)
        } else {
            try entry.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
