import ArgumentParser
import Foundation
import TobKit

@main
struct Tob: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "tob",
        abstract: "Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM).",
        discussion: """
        Dogfoods AppState, Scribe and Plugin (local Swift packages), shells out to
        the native chough and specsync binaries, and reads/writes Human Intent (HI)
        files and Obsidian vault notes directly.
        """,
        subcommands: [
            Env.self,
            Projects.self,
            Status.self,
            Chough.self,
            SpecSync.self,
            Doctor.self,
            HI.self,
            Notes.self,
            State.self,
            Log.self,
            Context.self,
            Guide.self,
            Image.self,
            Voice.self,
            Hc.self
        ]
    )
}

// MARK: - env

struct Env: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "env",
        abstract: "Print this machine's local tooling environment summary."
    )

    func run() throws {
        let kit = TobKit()
        print("🍎 \(kit.name) v\(kit.version)")
        print(kit.environmentSummary)
        print("workspace: \(kit.tobWorkspace.path)")
        print("vault:     \(kit.lifeNotesVault.path)")
        print("chough:    \(kit.choughBinary)")
        print("specsync:  \(kit.specsyncBinary)")
    }
}

// MARK: - chough

struct Chough: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "chough",
        abstract: "Run the native CorvidLabs `chough` binary (passthrough)."
    )

    @Option(name: .shortAndLong, help: "Project root for chough (default: the CorvidLabs chough project).")
    var root: String?

    @Argument(help: "Arguments forwarded to `chough`.")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let rootURL = root.map { URL(fileURLWithPath: $0) } ?? kit.choughProject
        let client = ChoughClient(executable: kit.choughBinary, root: rootURL)
        let result = try client.run(args)
        print(result.standardOutput, terminator: "")
        if !result.standardError.isEmpty {
            FileHandle.standardError.write(Data(result.standardError.utf8))
        }
        if result.exitCode != 0 {
            throw ExitCode(result.exitCode)
        }
    }
}

// MARK: - specsync

struct SpecSync: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "specsync",
        abstract: "Run the native `specsync` binary (passthrough)."
    )

    @Option(name: .shortAndLong, help: "Project root for specsync (default: the CorvidLabs chough project).")
    var root: String?

    @Argument(help: "Arguments forwarded to `specsync`.")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let rootURL = root.map { URL(fileURLWithPath: $0) } ?? kit.choughProject
        let client = SpecSyncClient(executable: kit.specsyncBinary, root: rootURL)
        let result = try client.run(args)
        print(result.standardOutput, terminator: "")
        if !result.standardError.isEmpty {
            FileHandle.standardError.write(Data(result.standardError.utf8))
        }
        if result.exitCode != 0 {
            throw ExitCode(result.exitCode)
        }
    }
}

// MARK: - doctor

struct Doctor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "doctor",
        abstract: "Run `chough status` and `specsync check` together in one combined report."
    )

    @Option(name: .shortAndLong, help: "Project root (default: the CorvidLabs chough project).")
    var root: String?

    mutating func run() async throws {
        let kit = TobKit()
        let rootURL = root.map { URL(fileURLWithPath: $0) } ?? kit.choughProject

        let chough = ChoughClient(executable: kit.choughBinary, root: rootURL)
        let specsync = SpecSyncClient(executable: kit.specsyncBinary, root: rootURL)

        print("═══ Tob doctor — \(rootURL.lastPathComponent) ═══")
        print()

        // chough status
        print("— chough status —")
        do {
            let result = try chough.status()
            print(result.standardOutput, terminator: "")
            if !result.standardError.isEmpty {
                FileHandle.standardError.write(Data(result.standardError.utf8))
            }
            if result.exitCode != 0 {
                print("(chough exited \(result.exitCode))")
            }
        } catch {
            print("(chough unavailable: \(error))")
        }
        print()

        // specsync check
        print("— specsync check —")
        do {
            let result = try specsync.check()
            print(result.standardOutput, terminator: "")
            if !result.standardError.isEmpty {
                FileHandle.standardError.write(Data(result.standardError.utf8))
            }
            if result.exitCode != 0 {
                print("(specsync exited \(result.exitCode))")
            }
        } catch {
            print("(specsync unavailable: \(error))")
        }

        print()
        print("═══ doctor complete ═══")
    }
}

// MARK: - hi

struct HI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "hi",
        abstract: "Read and write Human Intent (HI) markdown criterion files."
    )

    @Option(name: .shortAndLong, help: "Directory containing HI `.md` files (default: CorvidLabs/chough/hi).")
    var directory: String?

    @Argument(help: "Subcommand: list | read <name> | write <name> <content>")
    var command: String

    @Argument(help: "Criterion file name (e.g. gate.md).")
    var name: String?

    @Argument(help: "Content to write (for `write`).")
    var content: String?

    mutating func run() throws {
        let kit = TobKit()
        let dirURL = directory.map { URL(fileURLWithPath: $0) }
            ?? kit.choughProject.appendingPathComponent("hi", isDirectory: true)
        let client = HumanIntentClient(directory: dirURL)

        switch command {
        case "list":
            for url in client.listCriteria() {
                print(url.lastPathComponent)
            }
        case "read":
            guard let name else { throw ValidationError("read requires a criterion name") }
            guard let contents = client.read(named: name) else {
                print("HI criterion not found: \(name)")
                return
            }
            print(contents)
        case "write":
            guard let name, let content else {
                throw ValidationError("write requires a criterion name and content")
            }
            try client.write(named: name, content: content)
            print("wrote \(name) to \(dirURL.path)")
        default:
            throw ValidationError("unknown HI subcommand: \(command) (use list | read | write)")
        }
    }
}

// MARK: - notes

struct Notes: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "notes",
        abstract: "Read and append notes in the Obsidian vault (~/Life/_notes)."
    )

    @Argument(help: "Subcommand: list | read <relative-path> | append <relative-path> <title> <body>")
    var command: String

    @Argument(help: "Note path relative to the vault (e.g. README.md).")
    var path: String?

    @Argument(help: "Note title (for `append`).")
    var title: String?

    @Argument(help: "Note body (for `append`).")
    var body: String?

    mutating func run() throws {
        let kit = TobKit()
        let client = ObsidianClient(vault: kit.lifeNotesVault)

        switch command {
        case "list":
            for url in client.listNotes() {
                print(url.path.replacingOccurrences(of: kit.lifeNotesVault.path + "/", with: ""))
            }
        case "read":
            guard let path else { throw ValidationError("read requires a note path") }
            guard let contents = client.read(relativePath: path) else {
                print("note not found: \(path)")
                return
            }
            print(contents)
        case "append":
            guard let path, let title, let body else {
                throw ValidationError("append requires a path, title and body")
            }
            try client.appendEntry(relativePath: path, title: title, body: body)
            print("appended to \(path)")
        default:
            throw ValidationError("unknown notes subcommand: \(command) (use list | read | append)")
        }
    }
}

// MARK: - state

struct State: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "state",
        abstract: "Confirm AppState is wired into the `tob` toolkit."
    )

    func run() throws {
        // AppState is imported as a dependency; referencing it confirms the link.
        print("AppState dependency is linked in TobKit.")
        print("Use AppState's property wrappers (AppState, Slice, Dependency, …) from your Swift code.")
    }
}

// MARK: - log

struct Log: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "log",
        abstract: "Emit a few log lines through Scribe (TobKit's logger)."
    )

    @Option(name: .shortAndLong, help: "Log level: info | warning | error | debug")
    var level: String = "info"

    @Argument(help: "Message to log.")
    var message: String

    mutating func run() async throws {
        let logger = TobLogger(label: "tob")
        switch level.lowercased() {
        case "info": await logger.info(message)
        case "warning": await logger.warning(message)
        case "error": await logger.error(message)
        case "debug": await logger.debug(message)
        default: throw ValidationError("unknown level: \(level) (use info | warning | error | debug)")
        }
        await logger.flush()
    }
}

// MARK: - projects

/// A discovered local project on this Mac.
struct DiscoveredProject {
    let name: String
    let path: URL
    let kind: String        // "swift-package", "rust", "obsidian-vault", "other"
    let hasPackageSwift: Bool
    let hasChough: Bool
    let hasSpecSync: Bool
}

struct Projects: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "projects",
        abstract: "List known local projects on this Mac (the workspace TOB can reach into)."
    )

    @Option(name: .shortAndLong, help: "Root directory to scan (default: ~/Development).")
    var root: String?

    mutating func run() throws {
        let kit = TobKit()
        let rootURL = root.map { URL(fileURLWithPath: $0) } ?? kit.homeDirectory.appendingPathComponent("Development", isDirectory: true)

        // Known project roots worth surfacing in the workspace.
        let known: [URL] = [
            kit.homeDirectory.appendingPathComponent("Development/AppState", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/augur", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/plugin-swift6", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/scribe-swift6", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/starling", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Life/_notes", isDirectory: true),
        ]

        var found: [DiscoveredProject] = []
        for url in known where FileManager.default.fileExists(atPath: url.path) {
            let name = url.lastPathComponent
            let hasPkg = FileManager.default.fileExists(atPath: url.appendingPathComponent("Package.swift").path)
            let hasChough = FileManager.default.fileExists(atPath: url.appendingPathComponent(".chough").path)
            let hasSpec = FileManager.default.fileExists(atPath: url.appendingPathComponent(".specsync").path)
            let hasCargo = FileManager.default.fileExists(atPath: url.appendingPathComponent("Cargo.toml").path)
            let kind: String
            if url.lastPathComponent == "_notes" { kind = "obsidian-vault" }
            else if hasCargo { kind = "rust" }
            else if hasPkg { kind = "swift-package" }
            else { kind = "other" }
            found.append(DiscoveredProject(
                name: name,
                path: url,
                kind: kind,
                hasPackageSwift: hasPkg,
                hasChough: hasChough,
                hasSpecSync: hasSpec
            ))
        }

        print("📁 Workspace projects (root: \(rootURL.path))")
        for p in found {
            var tags: [String] = []
            if p.hasPackageSwift { tags.append("SPM") }
            if p.hasChough { tags.append("chough") }
            if p.hasSpecSync { tags.append("specsync") }
            let tagLine = tags.isEmpty ? "" : "  [\(tags.joined(separator: ", "))]"
            print("• \(p.name)  (\(p.kind))\(tagLine)")
            print("    \(p.path.path)")
        }
        if found.isEmpty {
            print("  (none found)")
        }
    }
}

// MARK: - status

/// Workspace dashboard: a quick read of each project that has chough or specsync.
struct Status: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Workspace dashboard — chough + specsync status across known projects."
    )

    mutating func run() async throws {
        let kit = TobKit()
        let projects: [URL] = [
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/AppState", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/augur", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true),
        ]

        print("📋 Workspace status")
        for url in projects where FileManager.default.fileExists(atPath: url.path) {
            print()
            print("— \(url.lastPathComponent) —")
            let hasChough = FileManager.default.fileExists(atPath: url.appendingPathComponent(".chough").path)
            let hasSpec = FileManager.default.fileExists(atPath: url.appendingPathComponent(".specsync").path)

            if hasChough {
                let chough = ChoughClient(executable: kit.choughBinary, root: url)
                do {
                    let result = try chough.status()
                    print(result.standardOutput, terminator: "")
                    if result.exitCode != 0 {
                        print("(chough exited \(result.exitCode))")
                    }
                } catch {
                    print("(chough unavailable: \(error))")
                }
            }
            if hasSpec {
                let spec = SpecSyncClient(executable: kit.specsyncBinary, root: url)
                do {
                    let result = try spec.check()
                    print(result.standardOutput, terminator: "")
                    if result.exitCode != 0 {
                        print("(specsync exited \(result.exitCode))")
                    }
                } catch {
                    print("(specsync unavailable: \(error))")
                }
            }
            if !hasChough && !hasSpec {
                print("  (no chough or specsync records)")
            }
        }
        print()
        print("🏁 workspace status complete")
    }
}

// MARK: - context

/**
 * TOB's own durable memory and cross-project briefing.
 *
 * Memory is organized into **domains** — topical directories/files under
 * `_tob/.tob/context/` (e.g. `general`, `personal`, `work`, `voice`, `image`, `todo`).
 * Each domain is its own `.md` file of dated entries, so you can remember and
 * recall by topic instead of one flat file. The default domain is `general`.
 *
 * Reads/writes context files in the `_tob` workspace so TOB can remember what's
 * happening across sessions, and shows a briefing of open chough sessions,
 * specsync status, and recent vault notes.
 */
struct Context: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "context",
        abstract: "TOB's cross-project briefing and durable memory (by domain).",
        subcommands: [Show.self, Remember.self, Recall.self, ListDomains.self, Search.self],
        defaultSubcommand: Show.self
    )

    /// The directory holding per-domain context files.
    static func contextDir(kit: TobKit) -> URL {
        kit.tobWorkspace.appendingPathComponent(".tob/context", isDirectory: true)
    }

    /// The context file for a given domain.
    static func contextFile(kit: TobKit, domain: String) -> URL {
        contextDir(kit: kit).appendingPathComponent("\(domain).md", isDirectory: false)
    }

    /// The default (backward-compatible) domain.
    static let defaultDomain = "general"

    /// Legacy flat context file (pre-domains) for backward compatibility.
    static func legacyContextFile(kit: TobKit) -> URL {
        kit.tobWorkspace.appendingPathComponent(".tob/context.md", isDirectory: false)
    }

    /// List all existing domain names (sorted).
    static func existingDomains(kit: TobKit) -> [String] {
        let dir = contextDir(kit: kit)
        guard let urls = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return []
        }
        return urls
            .filter { $0.pathExtension == "md" }
            .map { $0.deletingPathExtension().lastPathComponent }
            .sorted()
    }
}

/// `tob context` (default = show) — the cross-project briefing across all domains.
struct Show: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show",
        abstract: "Show TOB's cross-project briefing (chough, specsync, vault, all memory domains)."
    )

    @Option(name: .shortAndLong, help: "Memory domain to show (default = all).")
    var domain: String?

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default

        print("🧠 TOB context — \(kit.tobWorkspace.path)")
        print()

        // --- Chough: open session / health ---
        print("— chough —")
        let choughURL = kit.choughProject
        if fm.fileExists(atPath: choughURL.path) {
            let chough = ChoughClient(executable: kit.choughBinary, root: choughURL)
            do {
                let result = try chough.status()
                let output = result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
                if output.isEmpty {
                    print("  (no open session)")
                } else {
                    print(output, terminator: "")
                }
                if !result.standardError.isEmpty {
                    FileHandle.standardError.write(Data(result.standardError.utf8))
                }
                if result.exitCode != 0 {
                    print("  (chough status exited \(result.exitCode))")
                }
            } catch {
                print("  (chough unavailable: \(error))")
            }
        } else {
            print("  (chough project not found)")
        }
        print()

        // --- SpecSync across projects ---
        print("— specsync —")
        let specProjects: [URL] = [
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/AppState", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/augur", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true),
        ]
        var anySpec = false
        for url in specProjects where fm.fileExists(atPath: url.path) {
            let hasSpec = fm.fileExists(atPath: url.appendingPathComponent(".specsync").path)
            guard hasSpec else { continue }
            anySpec = true
            let spec = SpecSyncClient(executable: kit.specsyncBinary, root: url)
            do {
                let result = try spec.check()
                let ok = result.exitCode == 0
                let status = ok ? "✓" : "✗"
                print("  \(status) \(url.lastPathComponent)")
                let summary = result.standardOutput
                    .components(separatedBy: .newlines)
                    .first { $0.contains("coverage") || $0.contains("unchanged") || $0.contains("failed") }
                    .map { "     \($0)" } ?? ""
                if !summary.isEmpty { print(summary) }
            } catch {
                print("  ✗ \(url.lastPathComponent) (unavailable: \(error))")
            }
        }
        if !anySpec {
            print("  (no projects with specsync records)")
        }
        print()

        // --- Vault: recent notes ---
        print("— vault (\(kit.lifeNotesVault.lastPathComponent)) —")
        if fm.fileExists(atPath: kit.lifeNotesVault.path) {
            let client = ObsidianClient(vault: kit.lifeNotesVault)
            let notes = client.listNotes()
            let recent = notes.suffix(5)
            if recent.isEmpty {
                print("  (no notes)")
            } else {
                for url in recent {
                    print("  • \(url.path.replacingOccurrences(of: kit.lifeNotesVault.path + "/", with: ""))")
                }
            }
        } else {
            print("  (vault not found)")
        }
        print()

        // --- TOB memory by domain ---
        print("— memory —")
        let dir = Context.contextDir(kit: kit)
        let domains: [String]
        if let d = domain {
            domains = [d]
        } else {
            domains = Context.existingDomains(kit: kit)
        }

        var anyMemory = false
        for d in domains {
            let file = Context.contextFile(kit: kit, domain: d)
            if fm.fileExists(atPath: file.path) {
                anyMemory = true
                let contents = try String(contentsOf: file, encoding: .utf8)
                let trimmed = contents.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    print("  [\(d)]")
                    print(trimmed)
                    print()
                }
            }
        }

        // Backward-compat: legacy flat context.md
        let legacy = Context.legacyContextFile(kit: kit)
        if fm.fileExists(atPath: legacy.path) && domain == nil {
            anyMemory = true
            let contents = try String(contentsOf: legacy, encoding: .utf8)
            let trimmed = contents.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                print("  [general — legacy context.md]")
                print(trimmed)
                print()
            }
        }

        if !anyMemory {
            print("  (no durable context yet — use `tob context remember <text>` to start)")
        }
        print()
        print("🏁 context briefing complete")
    }
}

/// `tob context remember <text> [--domain <name>]` — append a dated entry to a memory domain.
struct Remember: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "remember",
        abstract: "Append a dated entry to a TOB memory domain."
    )

    @Argument(help: "Text to remember (multi-word input is joined automatically).")
    var text: [String]

    @Option(name: .shortAndLong, help: "Memory domain (default: general).")
    var domain: String?

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default
        let domain = domain ?? Context.defaultDomain
        let ctxFile = Context.contextFile(kit: kit, domain: domain)
        let dir = Context.contextDir(kit: kit)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let stamp = formatter.string(from: Date())
        let textValue = text.joined(separator: " ")
        let entry = "### \(stamp)\n\(textValue)\n"
        if fm.fileExists(atPath: ctxFile.path) {
            var existing = try String(contentsOf: ctxFile, encoding: .utf8)
            if !existing.hasSuffix("\n") { existing += "\n" }
            try (existing + entry).write(to: ctxFile, atomically: true, encoding: .utf8)
        } else {
            try entry.write(to: ctxFile, atomically: true, encoding: .utf8)
        }
        print("remembered: \(stamp) — \(textValue)  [domain: \(domain)]")
    }
}

/// `tob context recall [--domain <name>]` — show a memory domain's entries.
struct Recall: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "recall",
        abstract: "Show a TOB memory domain's entries."
    )

    @Option(name: .shortAndLong, help: "Memory domain (default: general).")
    var domain: String?

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default
        let domain = domain ?? Context.defaultDomain
        let ctxFile = Context.contextFile(kit: kit, domain: domain)
        guard fm.fileExists(atPath: ctxFile.path) else {
            print("No durable context in domain '\(domain)' yet. Use `tob context remember <text> --domain \(domain)` to start.")
            return
        }
        let contents = try String(contentsOf: ctxFile, encoding: .utf8)
        print(contents.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

/// `tob context list-domains` — list all memory domains.
struct ListDomains: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-domains",
        abstract: "List all TOB memory domains."
    )

    mutating func run() throws {
        let kit = TobKit()
        let dir = Context.contextDir(kit: kit)
        let domains = Context.existingDomains(kit: kit)
        if domains.isEmpty {
            print("No memory domains yet. Create one with: tob context remember <text> --domain <name>")
            return
        }
        print("🧠 TOB memory domains (\(dir.path)):")
        for d in domains {
            let file = Context.contextFile(kit: kit, domain: d)
            let exists = FileManager.default.fileExists(atPath: file.path)
            let marker = exists ? "•" : " "
            print("  \(marker) \(d)")
        }
    }
}

/// `tob context search <query>` — full-text search the Obsidian vault (`~/Life/_notes`).
struct Search: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "search",
        abstract: "Full-text search TOB's Obsidian vault (~/Life/_notes)."
    )

    @Argument(help: "Search query (case-insensitive, matches note contents).")
    var query: String

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default
        guard fm.fileExists(atPath: kit.lifeNotesVault.path) else {
            print("Vault not found at \(kit.lifeNotesVault.path)")
            return
        }
        let client = ObsidianClient(vault: kit.lifeNotesVault)
        let results = client.search(containing: query)
        if results.isEmpty {
            print("No vault notes matched '\(query)'.")
            return
        }
        print("🔍 Vault search: '\(query)' — \(results.count) match(es)")
        print()
        for (url, snippet) in results {
            let rel = url.path.replacingOccurrences(of: kit.lifeNotesVault.path + "/", with: "")
            print("  • \(rel)")
            print("    …\(snippet)…")
            print()
        }
    }
}

// MARK: - guide

/// Practical, copy-pasteable guidance for the tools TOB wraps — so TOB teaches
/// you how to use HI, specsync, and chough instead of just forwarding to them.
struct Guide: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "guide",
        abstract: "Guidance for the tools TOB wraps (hi, specsync, chough)."
    )

    @Argument(help: "Topic: hi | specsync | chough (omitted = list all topics)")
    var topic: String?

    mutating func run() {
        guard let topic else {
            print("📘 TOB guidance — pick a topic:")
            print()
            print("  tob guide hi        — how to read/write Human Intent criteria")
            print("  tob guide specsync  — how to run specsync checks")
            print("  tob guide chough    — how to use the chough binary")
            print()
            print("Run `tob guide <topic>` for practical, copy-pasteable examples.")
            return
        }

        switch topic.lowercased() {
        case "hi": runHIGuide()
        case "specsync": runSpecSyncGuide()
        case "chough": runChoughGuide()
        default:
            print("Unknown topic: \(topic) (use hi | specsync | chough)")
        }
    }

    private func runHIGuide() {
        print("📘 Human Intent (HI) — read/write criterion files")
        print()
        print("HI files live in a project's `hi/` directory (default: CorvidLabs/chough/hi).")
        print("Each file is one criterion with an ID that never moves.")
        print()
        print("Examples:")
        print()
        print("  # List all HI criteria in the default directory")
        print("  tob hi list")
        print()
        print("  # List criteria in a specific project")
        print("  tob hi --directory ~/Development/AppState/hi list")
        print()
        print("  # Read a criterion")
        print("  tob hi read gate.md")
        print()
        print("  # Write (create or overwrite) a criterion")
        print("  tob hi write scratch.md \"this is the criterion text\"")
        print()
        print("Tips:")
        print("  • One sentence per paragraph, blank line between paragraphs.")
        print("  • Each criterion has a stable ID — never reuse or renumber.")
        print("  • Nothing lands that you (the human) did not agree to.")
    }

    private func runSpecSyncGuide() {
        print("📘 SpecSync — validate specs against source code")
        print()
        print("specsync checks that your `.spec.md` files match your actual source.")
        print()
        print("Examples:")
        print()
        print("  # Check the default project (CorvidLabs/chough)")
        print("  tob specsync check")
        print()
        print("  # Check a specific project")
        print("  tob specsync --root ~/Development/AppState check")
        print()
        print("  # See detailed status")
        print("  tob specsync status")
        print()
        print("  # Re-validate everything (ignore cache)")
        print("  tob specsync --root ~/Development/AppState check --force")
        print()
        print("Tips:")
        print("  • Run `tob specsync check` before declaring a task done.")
        print("  • If you change source without updating specs, this catches the drift.")
        print("  • `⊘ Skipped N unchanged spec(s)` means specs already match — that's good.")
    }

    private func runChoughGuide() {
        print("📘 Chough — CorvidLabs agent session tool")
        print()
        print("chough manages agent sessions and the work flowing through them.")
        print()
        print("Examples:")
        print()
        print("  # Start a new session (required before most chough commands)")
        print("  tob chough session new <key>")
        print()
        print("  # See the current session status")
        print("  tob chough status")
        print()
        print("  # See what's next / due")
        print("  tob chough next")
        print()
        print("  # List all sessions")
        print("  tob chough session list")
        print()
        print("  # Run in a specific project")
        print("  tob chough --root ~/Development/AppState status")
        print()
        print("Tips:")
        print("  • `Error: no open session` means you need `chough session new <key>` first.")
        print("  • chough is a Rust binary at ~/.local/bin/chough — TOB forwards to it unchanged.")
    }
}

// MARK: - image

/// Resolve an executable name by searching PATH (so activated venvs are honored).
private func resolveExecutable(_ name: String) -> String? {
    guard let pathEnv = ProcessInfo.processInfo.environment["PATH"] else { return nil }
    for dir in pathEnv.components(separatedBy: ":") where !dir.isEmpty {
        let candidate = URL(fileURLWithPath: dir).appendingPathComponent(name).path
        if FileManager.default.isExecutableFile(atPath: candidate) {
            return candidate
        }
    }
    return nil
}

/**
 * Local image generation on this Mac.
 *
 * Shells out to a Python/diffusers backend (see research/image-gen.md).
 * Install Python + diffusers + a model, then drop a script at
 * `_tob/tools/image-gen.py` and wire this command to it.
 */
struct Image: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "image",
        abstract: "Local image generation on this Mac.",
        subcommands: [GenerateImage.self, ListModels.self],
        defaultSubcommand: GenerateImage.self
    )
}

/// `tob image generate <prompt>` — generate an image via Python/diffusers.
struct GenerateImage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Generate an image from a prompt (Python/diffusers shell-out)."
    )

    @Argument(help: "Image prompt (multi-word input is joined automatically).")
    var prompt: [String]

    @Option(name: .shortAndLong, help: "Model name (sd15, sdxl, flux-schnell, flux-dev, sdxl-turbo, qwen-image).")
    var model: String?

    @Option(name: .shortAndLong, help: "Output directory (default ~/Pictures/TOB/image).")
    var out: String?

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default
        let outDir = out.map { URL(fileURLWithPath: $0) }
            ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/image", isDirectory: true)
        try fm.createDirectory(at: outDir, withIntermediateDirectories: true, attributes: nil)

        let promptValue = prompt.joined(separator: " ")
        let script = kit.tobWorkspace.appendingPathComponent("tools/image-gen.py", isDirectory: false)

        if fm.fileExists(atPath: script.path) {
            var args: [String] = [promptValue]
            if let model { args += ["--model", model] }
            args += ["--out", outDir.path]
            // Resolve python3 from PATH so an activated venv is honored.
            let pythonPath = resolveExecutable("python3") ?? "/usr/bin/python3"
            let task = Process()
            task.executableURL = URL(fileURLWithPath: pythonPath)
            task.arguments = [script.path] + args
            try task.run()
            task.waitUntilExit()
            if task.terminationStatus != 0 {
                print("image-gen.py exited with status \(task.terminationStatus)")
            }
        } else {
            print("🖼️  image generate — Python/diffusers backend not yet set up.")
            print("   prompt: \(promptValue)")
            if let model { print("   model: \(model)") }
            print("   out: \(outDir.path)")
            print()
            print("   Set up locally, then drop a script at:")
            print("     \(script.path)")
            print()
            print("   Recommended local models (see research/image-gen.md):")
            print("     sd15      Stable Diffusion 1.5     ~2 GB   fast baseline")
            print("     sdxl      SDXL                     ~7 GB   quality default")
            print("     flux-schnell  FLUX.1 [schnell]    ~10-12 GB 4-step, fast+good")
            print("     flux-dev    FLUX.1 [dev]          ~24 GB  top quality (HF token)")
            print("     qwen-image  Qwen/Qwen-Image       ~20 GB  Qwen image gen (HF token)")
            print("     sdxl-turbo  SDXL Turbo/Lightning  ~2.5-7 GB ultra-fast")
            print()
            print("   Your 512 GB RAM makes all of these feasible; disk/download size is the")
            print("   binding constraint, not RAM.")
            print()
            print("   Install: pip install diffusers (in a venv), then download a model.")
            print("   Example: python3 tools/image-gen.py \"a cyberpunk cat\" --model sdxl --out ~/Pictures/TOB/image")
        }
    }
}

/// `tob image list-models` — list recommended local image models.
struct ListModels: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-models",
        abstract: "List recommended local image models."
    )

    mutating func run() {
        print("🖼️  Recommended local image models (see research/image-gen.md):")
        print()
        print("  sd15          Stable Diffusion 1.5     ~2 GB   fast baseline")
        print("  sdxl          SDXL                     ~7 GB   quality default")
        print("  flux-schnell  FLUX.1 [schnell]        ~10-12 GB  4-step, fast+good")
        print("  flux-dev      FLUX.1 [dev]            ~24 GB   top quality (HF token)")
        print("  qwen-image    Qwen/Qwen-Image         ~20 GB  Qwen image gen (HF token)")
        print("  sdxl-turbo    SDXL Turbo/Lightning    ~2.5-7 GB ultra-fast")
        print()
        print("  Your 512 GB RAM makes all of these feasible; disk/download size is the")
        print("  binding constraint, not RAM.")
    }
}

// MARK: - voice

/**
 * Local text-to-speech on this Mac.
 *
 * Baseline: macOS built-in `say` (zero install, works immediately).
 * Higher-quality paths (Piper / Kokoro / MLX Audio) are documented in
 * research/voice-models.md and can be wired in as shell-outs later.
 */
struct Voice: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "voice",
        abstract: "Local text-to-speech on this Mac.",
        subcommands: [Speak.self, GenerateVoice.self, ListVoices.self, DownloadVoices.self],
        defaultSubcommand: Speak.self
    )
}

/// `tob voice speak <text>` — speak aloud using the macOS built-in `say`.
struct Speak: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "speak",
        abstract: "Speak text aloud using the macOS built-in voice."
    )

    @Argument(help: "Text to speak (multi-word input is joined automatically).")
    var text: [String]

    @Option(name: .shortAndLong, help: "Voice name (e.g. Samantha, Daniel, Alex).")
    var voice: String?

    mutating func run() throws {
        let textValue = text.joined(separator: " ")
        var args: [String] = []
        if let voice { args += ["-v", voice] }
        args.append(textValue)

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        task.arguments = args
        try task.run()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            print("say exited with status \(task.terminationStatus)")
        }
    }
}

/// `tob voice list-voices` — list available macOS built-in voices.
struct ListVoices: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-voices",
        abstract: "List available macOS built-in voices."
    )

    mutating func run() throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        task.arguments = ["-v", "?"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try task.run()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        print(String(decoding: data, as: UTF8.self))
    }
}

/// `tob voice download` — open macOS System Settings to download enhanced voices.
struct DownloadVoices: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "download",
        abstract: "Open System Settings to download enhanced macOS voices."
    )

    mutating func run() throws {
        print("🔊 voice download — opening System Settings → Accessibility → Spoken Content → Voices")
        print("   Look for voices marked 'Enhanced' or 'High Quality' (e.g. Samantha, Daniel, Alex).")
        print("   Download them, then use: tob voice speak \"hello\" --voice Samantha")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["x-apple.systempreferences:com.apple.preference.accessibility"]
        try task.run()
        task.waitUntilExit()
    }
}

/// `tob voice generate <text> --engine kokoro --out <file>` — synthesize to file.
/// Shells out to Piper TTS (`--engine piper`, default) or Kokoro (`--engine kokoro`).
/// Piper needs `brew install piper-tts` (blocked on Python 3.15 onnxruntime wheels);
/// Kokoro runs from `~/venvs/kokoro` (Python 3.12) with the downloaded Kokoro-82M weights.
struct GenerateVoice: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Synthesize text to an audio file (Piper or Kokoro TTS shell-out)."
    )

    @Argument(help: "Text to synthesize (multi-word input is joined automatically).")
    var text: [String]

    @Option(name: .shortAndLong, help: "TTS engine: piper (default) or kokoro.")
    var engine: String?

    @Option(name: .shortAndLong, help: "Piper voice model name (e.g. en_us/lessac) or path to a .onnx model.")
    var voice: String?

    @Option(name: .shortAndLong, help: "Direct path to a Piper .onnx voice model (overrides --voice lookup).")
    var model: String?

    @Option(name: .long, help: "Kokoro-82M checkpoint path (default models/voice/kokoro-v1_0.pth).")
    var kokoroModel: String?

    @Option(name: .long, help: "Kokoro voice tensor path (default models/voice/af_heart.pt).")
    var kokoroVoice: String?

    @Option(name: .shortAndLong, help: "Kokoro speaking speed (default 1.0).")
    var speed: String?

    @Option(name: .shortAndLong, help: "Output audio file path (e.g. out.wav).")
    var out: String?

    mutating func run() throws {
        let textValue = text.joined(separator: " ")
        let kit = TobKit()
        let fm = FileManager.default

        let outPath = out.map { URL(fileURLWithPath: $0) }
            ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/voice/out.wav", isDirectory: false)
        if let dir = outPath.deletingLastPathComponent() as URL? {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }

        let engineName = engine ?? "piper"
        switch engineName {
        case "kokoro":
            try runKokoro(textValue: textValue, outPath: outPath, kit: kit, fm: fm)
        case "piper":
            try runPiper(textValue: textValue, outPath: outPath, kit: kit, fm: fm)
        default:
            print("🔊 voice generate — unknown engine '\(engineName)'. Use 'piper' or 'kokoro'.")
        }
    }

    /// Kokoro path: shell out to the Python 3.12 venv at ~/venvs/kokoro.
    private func runKokoro(textValue: String, outPath: URL, kit: TobKit, fm: FileManager) throws {
        let kokoroPython = kit.homeDirectory.appendingPathComponent("venvs/kokoro/bin/python", isDirectory: false)
        guard fm.fileExists(atPath: kokoroPython.path) else {
            print("🔊 voice generate — Kokoro venv not found at \(kokoroPython.path).")
            print("   Create it: /opt/homebrew/opt/python@3.12/bin/python3.12 -m venv ~/venvs/kokoro")
            print("   Then: source ~/venvs/kokoro/bin/activate && pip install kokoro soundfile")
            print("   See research/voice-models.md for setup.")
            return
        }
        let script = kit.tobWorkspace.appendingPathComponent("tools/voice-kokoro.py", isDirectory: false)
        guard fm.fileExists(atPath: script.path) else {
            print("🔊 voice generate — Kokoro helper script not found at \(script.path).")
            return
        }
        let defaultModel = kit.tobWorkspace.appendingPathComponent("models/voice/kokoro-v1_0.pth", isDirectory: false)
        let defaultVoice = kit.tobWorkspace.appendingPathComponent("models/voice/af_heart.pt", isDirectory: false)
        let modelPath = kokoroModel.map { URL(fileURLWithPath: $0) } ?? defaultModel
        let voicePath = kokoroVoice.map { URL(fileURLWithPath: $0) } ?? defaultVoice
        guard fm.fileExists(atPath: modelPath.path) else {
            print("🔊 voice generate — Kokoro model not found at \(modelPath.path).")
            print("   Download hexgrad/Kokoro-82M kokoro-v1_0.pth into models/voice/")
            return
        }
        guard fm.fileExists(atPath: voicePath.path) else {
            print("🔊 voice generate — Kokoro voice not found at \(voicePath.path).")
            print("   Download hexgrad/Kokoro-82M voices/af_heart.pt into models/voice/")
            return
        }

        let speedValue = speed ?? "1.0"
        let task = Process()
        task.executableURL = kokoroPython
        task.arguments = [script.path, textValue, modelPath.path, voicePath.path, outPath.path, speedValue]
        try task.run()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            print("kokoro exited with status \(task.terminationStatus)")
        } else {
            print("🔊 synthesized (kokoro): \(outPath.path)")
        }
    }

    /// Piper path: shell out to the piper CLI when it's installed.
    private func runPiper(textValue: String, outPath: URL, kit: TobKit, fm: FileManager) throws {
        let piperCandidates = [
            "/opt/homebrew/bin/piper",
            "/usr/local/bin/piper",
        ]
        guard let piper = piperCandidates.first(where: { fm.fileExists(atPath: $0) }) else {
            print("🔊 voice generate — Piper TTS not installed yet.")
            print("   text: \(textValue)")
            print("   out: \(outPath.path)")
            print()
            print("   Install: brew install piper-tts   (blocked on Python 3.15 onnxruntime wheels today)")
            print("   Alternative: tob voice generate \"hello\" --engine kokoro --out out.wav")
            print("   Download a voice (e.g. from https://github.com/OHF-Voice/piper1-gpl/releases):")
            print("     en_US-lessac-medium.onnx  (~63 MB, high quality, English)")
            print("   Then run again: tob voice generate \"hello\" --voice en_us/lessac --out out.wav")
            print("   See research/voice-models.md for full setup.")
            return
        }

        // Resolve the voice model path. Prefer --model (direct path), then --voice name lookup.
        let voiceName = voice ?? "en_us/lessac"
        let voiceCandidates = [
            model.map { URL(fileURLWithPath: $0) },
            kit.tobWorkspace.appendingPathComponent("voices/\(voiceName).onnx", isDirectory: false),
            kit.homeDirectory.appendingPathComponent(".local/share/piper/voices/\(voiceName).onnx", isDirectory: false),
            URL(fileURLWithPath: voiceName),
        ].compactMap { $0 }
        guard let voiceModel = voiceCandidates.first(where: { fm.fileExists(atPath: $0.path) }) else {
            print("🔊 voice generate — Piper installed at \(piper) but voice model not found.")
            print("   voice: \(voiceName)")
            if let model { print("   model: \(model)") }
            print("   looked for: \(voiceCandidates.map { $0.path }.joined(separator: "\n   "))")
            print()
            print("   Download a voice model, e.g.:")
            print("     mkdir -p \(kit.tobWorkspace.path)/voices")
            print("     # place en_US-lessac-medium.onnx + .onnx.json in that dir")
            print("   Then: tob voice generate \"hello\" --model voices/en_US-lessac-medium.onnx --out out.wav")
            return
        }

        let task = Process()
        task.executableURL = URL(fileURLWithPath: piper)
        // Piper reads text from stdin; pass the model and output file.
        task.arguments = ["--model", voiceModel.path, "--output_file", outPath.path]
        let inputPipe = Pipe()
        task.standardInput = inputPipe
        try task.run()
        let handle = inputPipe.fileHandleForWriting
        handle.write(Data(textValue.utf8))
        try handle.close()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            print("piper exited with status \(task.terminationStatus)")
        } else {
            print("🔊 synthesized: \(outPath.path)")
        }
    }
}

// MARK: - hc

/**
 * Drive Herdr Core (`hc`) natively from TOB.
 *
 * `hc` runs programs and coding agents in terminals that stay alive
 * (`/Users/tob/.local/bin/hc`). This subcommand forwards args to `hc` so TOB
 * can list, attach to, read, and manage Herdr terminals without leaving the
 * `tob` CLI.
 *
 * Examples:
 *
 *     tob hc ls
 *     tob hc run --bg --name w-issue --cwd . flint-worker "add tob hc support"
 *     tob hc read w-issue
 *     tob hc send w-issue "ping"
 */
struct Hc: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "hc",
        abstract: "Drive Herdr Core (`hc`) terminals from TOB."
    )

    @Argument(help: "Arguments forwarded to `hc` (e.g. `ls`, `run`, `read`, `send`).")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default
        guard fm.fileExists(atPath: kit.hcBinary) else {
            print("hc binary not found at \(kit.hcBinary)")
            print("Install Herdr Core, or point TOB at a different hc path.")
            throw ExitCode(1)
        }
        let client = HcClient(executable: kit.hcBinary)
        let result = try client.run(args)
        print(result.standardOutput, terminator: "")
        if !result.standardError.isEmpty {
            FileHandle.standardError.write(Data(result.standardError.utf8))
        }
        if result.exitCode != 0 {
            throw ExitCode(result.exitCode)
        }
    }
}
