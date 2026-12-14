import Foundation

/**
 * The agent vault: one root (default `~/Vault`, override with `TOB_VAULT`), an
 * `agents/` tree of agent notes, and a `people/` tree of human notes.
 *
 * `agents/` holds the agent notes — `models`, `projects`, `playbooks`,
 * `decisions`, `lessons`, and `inbox`, plus `AGENTS.md` and `index.md`. It is its
 * own git repo. `people/<name>` holds human notes: either a symlink to an
 * existing personal vault (linked in place, files never moved) or a new folder.
 *
 * Agents never read `people/`: `find` searches `agents/` only unless `--all` is
 * passed, and `--all` is for humans.
 */
public struct VaultPaths: Sendable {
    public let root: URL
    public let agents: URL
    public let people: URL

    public init(root: URL) {
        self.root = root
        self.agents = root.appendingPathComponent("agents", isDirectory: true)
        self.people = root.appendingPathComponent("people", isDirectory: true)
    }
}

/// Result of `tob vault add <name> [<path>]`.
public struct VaultAddResult: Sendable {
    /// Whether a new note directory (or symlink) was created.
    public let created: Bool
    /// The `people/<name>` directory that was (or would have been) created.
    public let url: URL
    /// The absolute path the directory was linked to, when a symlink was made.
    public let linkedTo: String?
}

public enum VaultError: Error, Equatable, CustomStringConvertible {
    case invalidName(String)
    case alreadyExists(String)
    case missingFolder(String)
    case git(String)
    case agentNotesOnly(String)

    public var description: String {
        switch self {
        case .invalidName(let n): return "invalid name: \(n)"
        case .alreadyExists(let n): return "already exists: \(n)"
        case .missingFolder(let f): return "missing folder: \(f)"
        case .git(let message): return message
        case .agentNotesOnly: return "tob vault new writes agent notes only; people write in their own vault (Obsidian)"
        }
    }
}

public struct VaultIndexEntry: Sendable, Equatable {
    public let folder: String
    public let filename: String
    public let title: String

    public init(folder: String, filename: String, title: String) {
        self.folder = folder
        self.filename = filename
        self.title = title
    }
}

public enum Vault {
    /// The agent-notes folders, in index order.
    public static let agentFolders: [String] = [
        "models", "projects", "playbooks", "decisions", "lessons", "inbox",
    ]

    /// Resolve the vault root: `$TOB_VAULT` when set (with `~` expanded), else `~/Vault`.
    public static func resolveRoot(env: String?, home: URL) -> URL {
        var raw = home.appendingPathComponent("Vault", isDirectory: true).path
        if let env, !env.isEmpty {
            raw = env
        }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    public static func paths(root: URL) -> VaultPaths {
        VaultPaths(root: root)
    }

    public static func agentsDirectory(root: URL) -> URL {
        root.appendingPathComponent("agents", isDirectory: true)
    }

    public static func peopleDirectory(root: URL) -> URL {
        root.appendingPathComponent("people", isDirectory: true)
    }

    /// The vault root with symlinks resolved, so a root opened through a symlink
    /// (`/tmp/<name>` → `/private/tmp/<name>`) and the notes under it are handled on one
    /// canonical path.
    public static func resolvedRoot(_ root: URL) -> URL {
        root.resolvingSymlinksInPath()
    }

    /// The vault-relative path of a note — `agents/inbox/<note>.md` — with symlinks resolved
    /// on both the root and the note. A vault reached through a symlinked root therefore prints
    /// relative note paths and never a resolved-prefix leak like `/privateagents/...`.
    /// The root is stripped only when the note path starts with the resolved root plus "/", so a
    /// note path outside the vault is returned unchanged instead of having matches stripped.
    public static func relativePath(of note: URL, root: URL) -> String {
        let rootPath = root.resolvingSymlinksInPath().path
        let notePath = note.resolvingSymlinksInPath().path
        let prefix = rootPath + "/"
        if notePath.hasPrefix(prefix) {
            return String(notePath.dropFirst(prefix.count))
        }
        let rawPrefix = root.standardizedFileURL.path + "/"
        if note.path.hasPrefix(rawPrefix) {
            return String(note.path.dropFirst(rawPrefix.count))
        }
        return notePath
    }

    /// One `tob vault find` output line, with the note path turned into a vault-relative one.
    /// rg/grep print matches as `<path>:<line>:<text>` and context lines (rg `-C 1`) as
    /// `<path>-<line>-<text>`, with `--` as the context separator. A bare `--` passes through;
    /// otherwise the note path is the longest prefix of the line that exists as a file and the
    /// rest of the line is kept unchanged after the relative path.
    public static func relativeFindLine(_ line: String, root: URL) -> String {
        if line == "--" { return line }
        var prefix = line
        while !prefix.isEmpty && !isExistingFile(prefix) {
            prefix = String(prefix.dropLast())
        }
        if prefix.isEmpty { return line }
        let printed = relativePath(of: URL(fileURLWithPath: prefix), root: root)
        return printed + String(line[prefix.endIndex...])
    }

    /// Whether `path` names an existing file (not a directory).
    private static func isExistingFile(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else { return false }
        return !isDirectory.boolValue
    }

    /// `^[a-z0-9][a-z0-9-]*$`.
    public static func isValidName(_ name: String) -> Bool {
        let characters = Array(name)
        guard let first = characters.first, let ascii = first.asciiValue else { return false }
        let firstOK = (48...57).contains(ascii) || (97...122).contains(ascii)
        guard firstOK else { return false }
        return characters.dropFirst().allSatisfy { character in
            guard let ascii = character.asciiValue else { return false }
            return (48...57).contains(ascii) || (97...122).contains(ascii) || ascii == 45
        }
    }

    /// Lowercase, collapse each run of anything outside `a-z0-9` to one `-`, trim
    /// leading/trailing dashes, cut to 60 characters.
    public static func slug(from title: String) -> String {
        let lowered = title.lowercased()
        var scalars: [Unicode.Scalar] = []
        var previousWasSeparator = false
        for scalar in lowered.unicodeScalars {
            let isAlphanumeric = (48...57).contains(scalar.value) || (97...122).contains(scalar.value)
            if isAlphanumeric {
                scalars.append(scalar)
                previousWasSeparator = false
            } else if !previousWasSeparator {
                scalars.append(Unicode.Scalar(45))
                previousWasSeparator = true
            }
        }
        var slug = ""
        slug.unicodeScalars.append(contentsOf: scalars)
        let trimmed = slug.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return String(trimmed.prefix(60))
    }

    /// The note template: front matter (`title`, `date`, `tags`, `source`) then the
    /// heading. Ends with a trailing newline.
    public static func noteContent(title: String, date: String) -> String {
        "---\ntitle: \(title)\ndate: \(date)\ntags: []\nsource: \n---\n\n# \(title)\n\n"
    }

    /// The `title:` front matter value, or nil when the note has none/empty. Only a
    /// line that starts with `title: ` counts (as the old script did). A value
    /// surrounded by one matching pair of YAML quotes (`"X"` or `'X'`) is the
    /// quoted scalar's contents, without the quotes.
    public static func frontMatterTitle(ofContents contents: String) -> String? {
        for line in contents.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("title: ") {
                var value = String(trimmed.dropFirst("title: ".count).trimmingCharacters(in: .whitespacesAndNewlines))
                if value.count >= 2,
                   (value.first == "\"" && value.last == "\"") || (value.first == "'" && value.last == "'") {
                    value = String(value.dropFirst().dropLast())
                }
                if !value.isEmpty { return value }
                return nil
            }
        }
        return nil
    }

    /// The display title of a note file: front matter `title:`, else the file name.
    public static func title(ofFile url: URL) -> String {
        let contents = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        if let title = frontMatterTitle(ofContents: contents), !title.isEmpty {
            return title
        }
        let name = url.lastPathComponent
        let fallback = name.hasSuffix(".md") ? String(name.dropLast(3)) : name
        return fallback.isEmpty ? name : fallback
    }

    /// Collect the index entries for every agent-notes folder, sorted by filename.
    /// Only regular files are indexed: a symlinked `.md` entry (or any other
    /// non-regular entry) is skipped, so the index never follows a link out of
    /// `agents/` — including into `people/` — and never reads a fifo or device
    /// (REQ-vault-5, REQ-vault-12).
    public static func indexEntries(agentsDir: URL) -> [VaultIndexEntry] {
        var entries: [VaultIndexEntry] = []
        for folder in agentFolders {
            let dir = agentsDir.appendingPathComponent(folder, isDirectory: true)
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.nameKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            let mdFiles = files.filter { file -> Bool in
                guard file.pathExtension == "md" else { return false }
                guard let values = try? file.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey]) else { return false }
                return values.isSymbolicLink != true && values.isRegularFile == true
            }.sorted { $0.path < $1.path }
            for file in mdFiles {
                entries.append(VaultIndexEntry(folder: folder, filename: file.lastPathComponent, title: title(ofFile: file)))
            }
        }
        return entries
    }

    /// Rebuild the `agents/index.md` content from entries, sections in
    /// models → projects → playbooks → decisions → lessons → inbox order.
    public static func indexContent(entries: [VaultIndexEntry]) -> String {
        var lines: [String] = [
            "# Agent vault index",
            "",
            "Rebuilt by `tob vault index`. Rules: [AGENTS.md](AGENTS.md). Search: `tob vault find '<regex>'`.",
        ]
        for folder in agentFolders {
            lines.append("")
            lines.append("## \(folder)")
            lines.append("")
            let folderEntries = entries
                .filter { $0.folder == folder }
                .sorted { $0.filename < $1.filename }
            if folderEntries.isEmpty {
                lines.append("- (empty)")
            } else {
                for entry in folderEntries {
                    lines.append("- [\(entry.title)](\(entry.folder)/\(entry.filename))")
                }
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Build the argv for the vault search: `rg -n -i --color=never -C 1 --glob '*.md'`
    /// when installed, else `grep -rniE -C 1 --include='*.md'`. `all` adds `-L` (rg) / `-S`
    /// (grep) so `people/` is searched too.
    public static func findArgs(
        regex: String,
        paths: [String],
        options: [String] = [],
        all: Bool = false,
        useRipgrep: Bool = true
    ) -> [String] {
        var argv: [String]
        if useRipgrep {
            argv = ["-n", "-i", "--color=never", "-C", "1", "--glob", "*.md"]
            if all { argv.append("-L") }
        } else {
            // BSD grep follows symlinks with -r -S. GNU grep rejects -S and
            // follows them with -R.
#if os(Linux)
            argv = [all ? "-RniE" : "-rniE", "-C", "1", "--include", "*.md"]
#else
            argv = ["-rniE", "-C", "1", "--include", "*.md"]
            if all { argv.append("-S") }
#endif
        }
        argv.append(contentsOf: options)
        argv.append("--")
        argv.append(regex)
        argv.append(contentsOf: paths)
        return argv
    }

    /// Create the vault layout under `root` (root, agents/ + six folders, people/, root
    /// README.md). Never overwrites existing files; returns the paths that were created.
    @discardableResult
    public static func createLayout(root: URL) -> [URL] {
        var created: [URL] = []

        func createDirIfMissing(_ url: URL) {
            if !FileManager.default.fileExists(atPath: url.path) {
                try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
                created.append(url)
            }
        }

        createDirIfMissing(root)
        let agents = agentsDirectory(root: root)
        createDirIfMissing(agents)
        for folder in agentFolders {
            createDirIfMissing(agents.appendingPathComponent(folder, isDirectory: true))
        }
        createDirIfMissing(peopleDirectory(root: root))

        let readme = root.appendingPathComponent("README.md", isDirectory: false)
        if !FileManager.default.fileExists(atPath: readme.path) {
            try? readmeContent().write(to: readme, atomically: true, encoding: .utf8)
            created.append(readme)
        }
        return created
    }

    /// Initialize `agents/` as a git repository (REQ-vault-7, q-21-3): a fresh
    /// vault's `agents/` is not a repo, so `tob vault sync` died with "fatal:
    /// not a git repository". Returns true when this call created the repo;
    /// an existing repo is never re-initialized.
    public static func ensureGitRepo(agentsDir: URL) throws -> Bool {
        guard !FileManager.default.fileExists(atPath: agentsDir.appendingPathComponent(".git").path) else {
            return false
        }
        try FileManager.default.createDirectory(at: agentsDir, withIntermediateDirectories: true)
        let result = try Shell.run("git", arguments: ["-C", agentsDir.path, "init", "-q"])
        guard result.exitCode == 0 else {
            throw VaultError.git("git init failed in \(agentsDir.path): \(result.standardError.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
        return true
    }

    /// The root README.md content: the layout and the agent rule.
    public static func readmeContent() -> String {
        """
        # Agent vault

        One vault, opened in Obsidian. Its root is this folder (`~/Vault`, override with `TOB_VAULT`).

        - `agents/` — the agent notes. Holds `models/`, `projects/`, `playbooks/`, `decisions/`,
          `lessons/`, and `inbox/`, plus `AGENTS.md` and `index.md`. `agents/` is its own git repo;
          `tob vault sync` commits here and never pushes.
        - `people/<name>/` — human notes. Either a symlink to an existing personal vault (linked in
          place, files never moved) or a new folder.

        ## Agent rule

        Agents never read `people/`. `tob vault find` searches `agents/` only unless `--all` is
        passed; `--all` is for humans.

        ## Notes

        - New agent notes go to `inbox/` via `tob vault new <folder> "<title>"`.
        - After writing notes, run `tob vault index` to rebuild `agents/index.md`, then
          `tob vault sync` to commit.
        """
    }

    /// `tob vault add <name> [<path>]`: symlink or create the `people/<name>` note dir.
    public static func addHuman(root: URL, name: String, linkPath: String? = nil) throws -> VaultAddResult {
        guard isValidName(name) else { throw VaultError.invalidName(name) }
        let people = peopleDirectory(root: root)
        let target = people.appendingPathComponent(name, isDirectory: true)
        if FileManager.default.fileExists(atPath: target.path) {
            throw VaultError.alreadyExists(name)
        }
        if let linkPath, !linkPath.isEmpty {
            let url = URL(fileURLWithPath: (linkPath as NSString).expandingTildeInPath, isDirectory: true)
            var isDirectory: Bool = false
            if let resource = try? url.resourceValues(forKeys: [.isDirectoryKey]) {
                isDirectory = resource.isDirectory ?? false
            }
            guard FileManager.default.fileExists(atPath: url.path), isDirectory else {
                throw VaultError.missingFolder(linkPath)
            }
            try FileManager.default.createSymbolicLink(at: target, withDestinationURL: url)
            return VaultAddResult(created: true, url: target, linkedTo: url.path)
        }
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true, attributes: nil)
        let stub = "# \(name)\n"
        try stub.write(to: target.appendingPathComponent("README.md", isDirectory: false), atomically: true, encoding: .utf8)
        return VaultAddResult(created: true, url: target, linkedTo: nil)
    }

    /// `tob vault new <folder> "<title>"`: dated note in the folder (relative to `agents/`,
    /// agent notes only — people write in their own vault, via `tob vault add`).
    public static func newNote(root: URL, folder: String, title: String) throws -> URL {
        var components = folder.split(separator: "/").map(String.init)
        // `new` writes agent notes only: accept a leading `agents/` prefix, but never `people/`.
        if let first = components.first, first == "agents" {
            components.removeFirst()
        }
        for component in components where component == "people" || component == ".." || component.hasPrefix("../") {
            throw VaultError.agentNotesOnly(folder)
        }
        let base = agentsDirectory(root: root)
        var dir = base
        if !components.isEmpty {
            dir = base.appendingPathComponent(components.joined(separator: "/"), isDirectory: true)
        }
        guard FileManager.default.fileExists(atPath: dir.path) else {
            throw VaultError.missingFolder(folder)
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: Date())
        let slug = slug(from: title)
        let filename = "\(dateString)-\(slug).md"
        let url = dir.appendingPathComponent(filename, isDirectory: false)
        if FileManager.default.fileExists(atPath: url.path) {
            throw VaultError.alreadyExists(filename)
        }
        try noteContent(title: title, date: dateString).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// The directories `find` searches: `agents/` always, plus `people/` when `all`.
    public static func searchPaths(root: URL, all: Bool) -> [URL] {
        if all {
            return [agentsDirectory(root: root), peopleDirectory(root: root)]
        }
        return [agentsDirectory(root: root)]
    }

    /// The sorted child names of a vault folder: `agents/` by default, or a subpath such
    /// as `agents/inbox`, `people`, or `people/<name>`. Components after a leading
    /// `agents/` or `people/` join onto the vault root; anything else joins onto `agents/`.
    public static func listChildren(root: URL, folder: String? = nil) throws -> [String] {
        let components = (folder ?? "").split(separator: "/").map(String.init)
        var base: URL = agentsDirectory(root: root)
        if let first = components.first, first == "people" || first == "agents" {
            base = root
        }
        var dir = base
        if !components.isEmpty {
            dir = base.appendingPathComponent(components.joined(separator: "/"), isDirectory: true)
        }
        guard FileManager.default.fileExists(atPath: dir.path) else {
            throw VaultError.missingFolder(folder ?? "agents")
        }
        let resolvedDir = dir.resolvingSymlinksInPath()
        let children = (try? FileManager.default.contentsOfDirectory(at: resolvedDir, includingPropertiesForKeys: [.nameKey], options: [.skipsHiddenFiles])) ?? []
        return children.map { $0.lastPathComponent }.sorted()
    }

    /// The most recent agent notes under the vault's `agents/` tree, sorted by path and
    /// capped at `limit` (newest last). A missing vault or no notes yields an empty list.
    /// The generated `index.md` is bookkeeping, not a note, and is skipped.
    public static func recentNotes(root: URL, limit: Int = 5) -> [URL] {
        let agents = agentsDirectory(root: root)
        guard FileManager.default.fileExists(atPath: agents.path) else { return [] }
        guard let enumerator = FileManager.default.enumerator(
            at: agents,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        var files: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "md" && url.lastPathComponent != "index.md" {
            files.append(url)
        }
        return Array(files.sorted { $0.path < $1.path }.suffix(limit))
    }
}

// MARK: - sync / push

public enum VaultSync {
    public struct Result: Sendable {
        public let committed: Bool
        public let output: String
    }

    /// Rebuild the index, then `git add -A` + commit inside `agents/`. Never pushes.
    public static func run(agentsDir: URL, message: String? = nil, now: Date = Date()) throws -> Result {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let defaultMessage = "Vault notes \(formatter.string(from: now))"
        let commitMessage = message ?? defaultMessage

        // Rebuild the index first, then commit whatever changed (the index itself is committed).
        let entries = Vault.indexEntries(agentsDir: agentsDir)
        let content = Vault.indexContent(entries: entries)
        let indexURL = agentsDir.appendingPathComponent("index.md", isDirectory: false)
        try content.write(to: indexURL, atomically: true, encoding: .utf8)

        let add = try Shell.run("git", arguments: ["-C", agentsDir.path, "add", "-A"])
        if add.exitCode != 0 { throw VaultError.git("git add failed in \(agentsDir.path): \(add.standardError.trimmingCharacters(in: .whitespacesAndNewlines))") }
        let diff = try Shell.run("git", arguments: ["-C", agentsDir.path, "diff", "--cached", "--quiet"])
        if diff.exitCode == 0 { return Result(committed: false, output: "nothing to commit") }
        let commit = try Shell.run("git", arguments: ["-C", agentsDir.path, "commit", "-q", "-m", commitMessage])
        if commit.exitCode != 0 { throw VaultError.git("git commit failed in \(agentsDir.path): \(commit.standardError.trimmingCharacters(in: .whitespacesAndNewlines))") }
        let log = try Shell.run("git", arguments: ["-C", agentsDir.path, "log", "--oneline", "-1"])
        return Result(committed: true, output: log.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

public enum VaultPush {
    /// `git pull --rebase` then `git push` inside `agents/`. Leif's call.
    public static func run(agentsDir: URL) throws -> String {
        let pull = try Shell.run("git", arguments: ["-C", agentsDir.path, "pull", "--rebase"])
        if pull.exitCode != 0 { throw VaultError.git("git pull --rebase failed in \(agentsDir.path): \(pull.standardError.trimmingCharacters(in: .whitespacesAndNewlines))") }
        let push = try Shell.run("git", arguments: ["-C", agentsDir.path, "push"])
        if push.exitCode != 0 { throw VaultError.git("git push failed in \(agentsDir.path): \(push.standardError.trimmingCharacters(in: .whitespacesAndNewlines))") }
        let log = try Shell.run("git", arguments: ["-C", agentsDir.path, "log", "--oneline", "-1"])
        return log.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
