import Foundation

/// The bounded project-marker scan — ONE contract shared by every command
/// that discovers projects (REQ-core-10): depth cap 4 levels below the root,
/// entry cap 2000, and a truncation line on stderr when the entry cap is hit.
/// Depth comes from the enumerator's own level, which counts hierarchy steps
/// regardless of symlinks (a symlinked folder inside the root gets the root's
/// traversal depth, not its target's).
public struct ProjectScan {
    public static let maxDepth = 4
    public static let maxEntries = 2000
    /// Markers that identify a project root. `Cargo.toml` implies rust; the
    /// others are reported via their flags.
    public static let markers = ["Package.swift", ".chough", ".specsync", "Cargo.toml"]

    /// One discovered project: the directory plus which markers it carries.
    public struct Project {
        public let url: URL
        public let markers: Set<String>
    }

    /// Walk `root` bounded, returning every directory (never the root itself)
    /// that contains at least one marker. Hidden/build dirs are not descended.
    public static func find(root: URL, markers: Set<String> = Set(ProjectScan.markers), fileManager: FileManager = .default) -> [Project] {
        let enumerator = fileManager.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey])
        var found: [Project] = []
        var visited = 0
        while let item = enumerator?.nextObject() as? URL {
            visited += 1
            if visited > maxEntries {
                FileHandle.standardError.write(Data("scan truncated at \(maxEntries) entries under \(root.path)\n".utf8))
                break
            }
            let depth = (enumerator?.level ?? 0) - 1
            if depth > maxDepth { enumerator?.skipDescendants(); continue }
            let name = item.lastPathComponent
            if name == ".git" || name == ".build" || name == "node_modules" || name == "target" {
                enumerator?.skipDescendants(); continue
            }
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: item.path, isDirectory: &isDir), isDir.boolValue else { continue }
            let carried = Set(markers.filter { fileManager.fileExists(atPath: item.appendingPathComponent($0).path) })
            if !carried.isEmpty {
                found.append(Project(url: item, markers: carried))
                enumerator?.skipDescendants()  // don't descend into project dirs
            }
        }
        return found
    }
}
