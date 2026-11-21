import ArgumentParser
import Foundation
import TobKit

@main
struct Tob: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "tob",
        abstract: "Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM).",
        discussion: """
        TOB's value-add layer: durable cross-project memory (context), a workspace
        dashboard (status/doctor), local image and voice, and an environment
        snapshot. `tob hc` forwards to Herdr Core (`hc`) unchanged. chough,
        specsync, and hi are not forwarded — run those binaries directly.
        TobKit links AppState, Scribe and Plugin (local Swift packages).
        """,
        version: "0.1.0",
        subcommands: [
            Env.self,
            Projects.self,
            Status.self,
            Doctor.self,
            Notes.self,
            State.self,
            Log.self,
            Context.self,
            Guide.self,
            Image.self,
            Voice.self,
            Hc.self,
            Omlx.self,
            Dashboard.self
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
        print("hc:        \(kit.hcBinary)")
        print(kit.orchestraSummary)
    }
}

/// Render a `chough status` result for a human reader.
///
/// `chough status` writes "Error: no open session…" to stderr and exits 1 when there is no
/// open session — a benign state that looks like a crash. This distinguishes that case (a
/// muted hint) from a real failure (a one-line note), and never dumps raw stderr to the
/// terminal, which races buffered stdout and prints the error at the top of the report.
func renderChoughStatus(_ result: Shell.Result, indent: String) {
    let out = result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
    if out.isEmpty {
        if result.standardError.lowercased().contains("no open session") {
            print("\(indent)(no open chough session — run `chough session new <key>` to start one)")
        } else if result.exitCode != 0 {
            let first = result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
                .split(whereSeparator: { $0 == "\n" }).first.map(String.init) ?? "(no message)"
            print("\(indent)(chough status exited \(result.exitCode): \(first))")
        } else {
            print("\(indent)(no open chough session — run `chough session new <key>` to start one)")
        }
        return
    }
    print(out, terminator: "")
    if result.exitCode != 0 {
        let first = result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0 == "\n" }).first.map(String.init) ?? ""
        if !first.isEmpty {
            print("\(indent)(chough exited \(result.exitCode): \(first))")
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
            renderChoughStatus(result, indent: "")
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

// MARK: - notes

struct Notes: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "notes",
        abstract: "Read and append notes in the Obsidian vault (~/Private/notes)."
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
                    renderChoughStatus(result, indent: "")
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
                renderChoughStatus(result, indent: "  ")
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

/// `tob context search <query>` — full-text search the Obsidian vault (`~/Private/notes`).
struct Search: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "search",
        abstract: "Full-text search TOB's Obsidian vault (~/Private/notes)."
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

/// Copy-pasteable reference. chough, specsync, and hi are the real binaries.
/// Herdr is `hc`, and `tob hc` forwards to it.
struct Guide: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "guide",
        abstract: "Copy-pasteable reference for chough, specsync, hi, and the model orchestra."
    )

    @Argument(help: "Topic: hi | specsync | chough | models (omitted = list all topics)")
    var topic: String?

    mutating func run() {
        guard let topic else {
            print("📘 TOB guidance — pick a topic:")
            print()
            print("  tob guide hi        — how to read/write Human Intent criteria")
            print("  tob guide specsync  — how to run specsync checks")
            print("  tob guide chough    — how to use the chough binary")
            print("  tob guide models    — which local oMLX model sits in which seat")
            print()
            print("Run `tob guide <topic>` for practical, copy-pasteable examples.")
            return
        }

        switch topic.lowercased() {
        case "hi": runHIGuide()
        case "specsync": runSpecSyncGuide()
        case "chough": runChoughGuide()
        case "models": runModelsGuide()
        default:
            print("Unknown topic: \(topic) (use hi | specsync | chough | models)")
        }
    }

    private func runHIGuide() {
        print("📘 Human Intent (HI) — read/write criterion files")
        print()
        print("HI files live in a project's `hi/` directory (default: CorvidLabs/chough/hi).")
        print("Each file is one criterion with an ID that never moves.")
        print()
        print("Run the `hi` CLI directly. `tob` does not forward it.")
        print()
        print("Examples:")
        print()
        print("  hi --help")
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
        print("Run the `specsync` binary directly. `tob` does not forward it.")
        print("`tob status` and `tob doctor` still call it when they build the dashboard.")
        print()
        print("Examples:")
        print()
        print("  specsync check")
        print("  specsync --root ~/Development/AppState check --force")
        print("  specsync status")
        print()
        print("Tips:")
        print("  • Run `specsync check` before declaring a task done.")
        print("  • If you change source without updating specs, this catches the drift.")
        print("  • `⊘ Skipped N unchanged spec(s)` means specs already match — that's good.")
    }

    private func runChoughGuide() {
        print("📘 Chough — CorvidLabs agent session tool")
        print()
        print("chough manages agent sessions and the work flowing through them.")
        print()
        print("Run the `chough` binary directly. `tob` does not forward it.")
        print("`tob status` and `tob doctor` still call it when they build the dashboard.")
        print()
        print("Examples:")
        print()
        print("  chough session new <key>")
        print("  chough status")
        print("  chough next")
        print("  chough session list")
        print("  chough --root ~/Development/AppState status")
        print()
        print("Tips:")
        print("  • `Error: no open session` means you need `chough session new <key>` first.")
        print("  • chough is a Rust binary at ~/.local/bin/chough.")
        print("  • `chough checkpoint` is a gate. Native status decides it. It is not a save point you can roll back.")
    }

    private func runModelsGuide() {
        let kit = TobKit()
        print("📘 Local model orchestra")
        print()
        print(kit.orchestraSummary)
        print()
        print("Launch (tob hc forwards to hc; both are the same Herdr Core):")
        print("  tob hc run --bg --name w-<issue> --cwd <checkout> flint-worker \"<task>\"")
        print("  tob hc run --bg --name r-<issue> --cwd <checkout> qwen38-reviewer \"<diff>\"")
        print("  tob hc run --bg --name r2-<issue> --cwd <checkout> flint-reviewer \"<diff Flint did not write>\"")
        print("  tob hc run --bg --name r3-<issue> --cwd <checkout> inkling2-reviewer \"<second check from another family>\"")
        print()
        print("Pi's subagent package is off. Start agents with hc or tob hc.")
        print("The orchestra is all on oMLX at http://127.0.0.1:8000/v1 (Pi provider `omlx`).")
        print("Pi's default chat model is omlx/Qwen3.8-27B-oQ6e-mtp. Herdr templates pin their own models.")
        print("No local model remembers Chough. Put the house rules in the prompt.")
        print("Server status: `tob omlx status` (sections: Server, Memory, Models, Usage, Live, SSD cache; flags: `--url`, `--range`, `--json`).")
        print("Details: docs/MODELS.md")
    }
}

// MARK: - omlx

/**
 * Local oMLX model server status.
 *
 * `tob omlx status` reads the local oMLX server (default `http://127.0.0.1:8000`,
 * override with `--url`) and prints a human-readable report with the sections
 * Server, Memory (with a text bar), Models (aligned table, ●/○ for loaded),
 * Usage (`--range`), Live, and SSD cache. `tob omlx status --json` prints one
 * combined JSON object (no secrets).
 */
struct Omlx: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "omlx",
        abstract: "Local oMLX model server status (server, memory, models, usage, live, SSD cache).",
        subcommands: [OmlxStatus.self]
    )
}

/// `tob omlx status` — report on the local oMLX server.
struct OmlxStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show oMLX server status, memory, models, usage, live requests, and SSD cache."
    )

    @Option(name: .shortAndLong, help: "Base URL of the oMLX server (default: http://127.0.0.1:8000).")
    var url: String?

    @Option(name: .shortAndLong, help: "Usage range: today | yesterday | 7d | 30d | 90d | month (default: today).")
    var range: String?

    @Flag(help: "Print one combined JSON object instead of the pretty report.")
    var json: Bool = false

    mutating func run() async throws {
        let baseURL = OmlxClient.baseURL(from: url)
        let apiKey = OmlxClient.resolveAPIKey()
        let client = OmlxClient(baseURL: baseURL, apiKey: apiKey)
        let rangeValue = normalizeUsageRange(range)

        let status: OmlxServerStatus
        let models: OmlxModelsStatus
        let usage: OmlxUsage
        do {
            status = try await client.fetchStatus()
            models = try await client.fetchModels()
            usage = try await client.fetchUsage(range: rangeValue)
        } catch {
            if let clientError = error as? OmlxClientError {
                if case .unreachable(let url) = clientError {
                    print("oMLX is not reachable at \(url) (start it with: omlx start)")
                    throw ExitCode(1)
                }
            }
            FileHandle.standardError.write(Data("oMLX status failed: \(error)\n".utf8))
            throw ExitCode(1)
        }

        let cache = await client.cacheInfo()
        let service = await client.serviceState()

        if json {
            let report = OmlxStatusReport(server: status, models: models, usage: usage, cache: cache, service: service)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(report), let printed = String(data: data, encoding: .utf8) {
                print(printed)
            } else {
                FileHandle.standardError.write(Data("failed to encode oMLX status JSON\n".utf8))
                throw ExitCode(1)
            }
            return
        }

        print("🖥️  tob omlx status — \(baseURL.absoluteString)")
        print()
        print("── Server ──")
        print("  status:            \(status.status ?? "-")")
        print("  version:           \(status.version ?? "-")")
        print("  uptime:            \(formatUptime(status.uptimeSeconds))")
        print("  models:            \(status.modelsLoaded ?? 0) loaded / \(status.modelsDiscovered ?? 0) discovered / \(status.modelsLoading ?? 0) loading")
        if let defaultModel = status.defaultModel {
            print("  default model:     \(defaultModel)")
        }
        if let kernels = status.customKernels, !kernels.isEmpty {
            let names = kernels.keys.sorted().joined(separator: ", ")
            print("  custom kernels:    \(names)")
        }
        print()

        print("── Memory ──")
        let memoryUsed = status.modelMemoryUsed ?? 0
        let memoryMax = status.modelMemoryMax ?? 0
        print("  model memory:      \(formatGiB(memoryUsed)) GiB / \(formatGiB(memoryMax)) GiB")
        let bar = textBar(used: memoryUsed, maximum: memoryMax, width: 30)
        let memoryPercent = memoryMax > 0 ? (memoryUsed / memoryMax) * 100 : 0
        print("  [\(bar)]  \(String(format: "%.0f", memoryPercent))%")
        print()

        print("── Models ──")
        renderOmlxModels(models.models ?? [])
        print()

        print("── Usage (\(rangeValue)) ──")
        renderOmlxUsage(usage)
        print()

        print("── Live ──")
        print("  active requests:  \(status.activeRequests ?? 0)")
        print("  waiting:          \(status.waitingRequests ?? 0)")
        print()

        print("── SSD cache ──")
        print("  cache dir:         \(cache.directory ?? "-")")
        print("  used:              \(formatGiB(cache.usedBytes)) GiB / \(formatGiB(cache.maxBytes)) GiB")
        print()

        print("🏁 tob omlx status complete")
    }

    /// Render the per-model table from `/v1/models/status`.
    private func renderOmlxModels(_ models: [OmlxModelStatus]) {
        guard !models.isEmpty else {
            print("  (no models reported)")
            return
        }
        var rows: [[String]] = []
        for model in models {
            let sizeBytes = model.actualSize ?? model.estimatedSize ?? 0
            let marker = model.loaded == true ? "●" : "○"
            let contextLength = model.modelContextLength.map { String(format: "%.0f", $0) } ?? "-"
            let efforts = (model.reasoningEfforts ?? model.reasoningLevels ?? []).joined(separator: ",")
            let pinned = model.pinned == true ? "yes" : "no"
            rows.append([
                marker,
                model.id ?? "-",
                "\(formatGiB(sizeBytes)) GiB",
                contextLength,
                efforts.isEmpty ? "-" : efforts,
                pinned,
            ])
        }
        let columnCount = rows.first?.count ?? 0
        var widths = Array(repeating: 0, count: columnCount)
        for row in rows {
            for (index, cell) in row.enumerated() where index < columnCount {
                if cell.count > widths[index] { widths[index] = cell.count }
            }
        }
        for row in rows {
            var line = "  "
            for (index, cell) in row.enumerated() where index < widths.count {
                let width = widths[index]
                var padded = cell
                if padded.count < width { padded += String(repeating: " ", count: width - padded.count) }
                line += padded
                if index < row.count - 1 { line += "  " }
            }
            print(line)
        }
    }

    /// Render the usage section for the requested range.
    private func renderOmlxUsage(_ usage: OmlxUsage) {
        let totals = usage.totals
        print("  requests:          \(totals?.requests ?? 0)")
        print("  prompt tokens:     \(formatTokenCount(totals?.promptTokens))")
        print("  completion tokens: \(formatTokenCount(totals?.completionTokens))")
        print("  cached tokens:     \(formatTokenCount(totals?.cachedTokens))")
        print("  total tokens:      \(formatTokenCount(totals?.totalTokens))")
        print("  cache efficiency:  \(formatPercent(totals?.cacheEfficiency))")
        print("  prefill tok/s:      \(formatTps(totals?.prefillTps))")
        print("  generation tok/s:   \(formatTps(totals?.generationTps))")
        if let models = usage.models, !models.isEmpty {
            print("  per model:")
            for model in models {
                print("    \(model.modelId ?? "-")  requests: \(model.requests ?? 0)  total tokens: \(formatTokenCount(model.totalTokens))")
            }
        }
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

    @Option(name: .shortAndLong, help: "Model name (sd15, sdxl, sdxl-turbo, flux-schnell, flux-dev, qwen-image, qwen-image-2.1; see `tob image list-models`).")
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
            // Resolve python3 from the local image venv when present, else from PATH.
            let pythonPath = TobKit.ImageBackend.resolvePython()
            let task = Process()
            task.executableURL = URL(fileURLWithPath: pythonPath)
            task.arguments = [script.path] + args
            try task.run()
            task.waitUntilExit()
            if task.terminationStatus != 0 {
                print("image-gen.py exited with status \(task.terminationStatus) using \(pythonPath)")
            }
            throw ExitCode(task.terminationStatus)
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
            print("     qwen-image-2.1  Qwen/Qwen-Image-2.1 ~31 GB  Qwen 7B t2i+edit/RGBA (HF token)")
            print("     sdxl-turbo  SDXL Turbo/Lightning  ~2.5-7 GB ultra-fast")
            print()
            print("     Gating: flux-schnell, flux-dev, qwen-image and qwen-image-2.1 are HF-gated — they need")
            print("     a Hugging Face login and the terms accepted; none are installed yet.")
            print("     sd15 / sdxl / sdxl-turbo are un-gated and download directly.")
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

    /// Pad `value` out to `width` with trailing spaces so the table columns align.
    private static func padded(_ value: String, to width: Int) -> String {
        value + String(repeating: " ", count: max(0, width - value.count))
    }

    @Flag(name: .long, help: "Print one JSON object instead of the text table.")
    var json: Bool = false

    mutating func run() {
        if json {
            let report = TobKit.ImageModelsReport(models: TobKit.imageModels.map { m in
                TobKit.ImageModelReport(model: m, installed: TobKit.imageModelInstalled(m))
            })
            if let data = try? TobKit.encodeImageModelsReport(report), let printed = String(data: data, encoding: .utf8) {
                print(printed)
            }
            return
        }
        print("🖼️  Recommended local image models (see research/image-gen.md):")
        print()
        let nameWidth = TobKit.imageModels.map { $0.name.count }.max() ?? 0
        let labelWidth = TobKit.imageModels.map { $0.label.count }.max() ?? 0
        let sizeWidth = TobKit.imageModels.map { $0.size.count }.max() ?? 0
        for m in TobKit.imageModels {
            print("  \(Self.padded(m.name, to: nameWidth))          \(Self.padded(m.label, to: labelWidth))    \(Self.padded(m.size, to: sizeWidth))   \(m.notes)")
            print("                 repo: \(m.repo ?? "-") · gated: \(m.gated ? "yes" : "no") · installed: \(TobKit.imageModelInstalled(m) ? "yes" : "no")")
        }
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

/// `tob voice generate <text> --out <file>` — synthesize to file using Kokoro-82M.
/// Shells out to the Python 3.12 venv at ~/venvs/kokoro (kokoro + soundfile).
/// Weights: models/voice/kokoro-v1_0.pth + models/voice/af_heart.pt (hexgrad/Kokoro-82M).
struct GenerateVoice: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Synthesize text to an audio file (Kokoro-82M TTS shell-out)."
    )

    @Argument(help: "Text to synthesize (multi-word input is joined automatically).")
    var text: [String]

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

        // Kokoro path: shell out to the Python 3.12 venv at ~/venvs/kokoro.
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
}

// MARK: - hc

/**
 Drive Herdr Core (`hc`) from TOB.

 `hc` runs programs and coding agents in terminals that stay alive.
 This subcommand forwards every argument to that binary. chough, specsync,
 and hi are not forwarded here.

 Examples:

     tob hc ls
     tob hc run --bg --name w-issue --cwd . flint-worker "add the feature"
     tob hc read w-issue
     tob hc -- --help
 */
struct Hc: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "hc",
        abstract: "Forward arguments to Herdr Core (`hc`)."
    )

    @Argument(parsing: .remaining, help: "Arguments forwarded to `hc`. Use `--` before flags (for example `tob hc -- --help`).")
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



// MARK: - dashboard

/// `tob dashboard`: a live, one-screen HTML status page, rebuilt every minute.
struct Dashboard: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A live, one-screen HTML status page (oMLX, agents, downloads, tests), rebuilt every minute.",
        discussion: """
        `tob dashboard` (or `tob dashboard run`) keeps the page fresh in the foreground.
        `tob dashboard install` keeps it running in the background as a LaunchAgent that starts at login.
        `tob dashboard open` opens the page. Reads oMLX, `hc ls`, git and gh; never prints a key.
        """,
        subcommands: [DashboardRun.self, DashboardOpen.self, DashboardInstall.self, DashboardUninstall.self],
        defaultSubcommand: DashboardRun.self
    )
}

enum DashboardDefaults {
    static let dataDir = "~/local-ai-bakeoff/dashboard"
    static let label = "dev.0xleif.tob.dashboard"
    static var plist: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist") }
    static var log: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/tob-dashboard.log") }
    static func expand(_ path: String) -> URL { URL(fileURLWithPath: (path as NSString).expandingTildeInPath) }
    static func buildOnce(dataDir: URL, url: String?) async throws -> DashboardPaths {
        try FileManager.default.createDirectory(at: dataDir, withIntermediateDirectories: true)
        let paths = DashboardPaths.defaults(dataDirectory: dataDir)
        let client = OmlxClient(baseURL: OmlxClient.baseURL(from: url), apiKey: OmlxClient.resolveAPIKey())
        var state = (try? JSONDecoder().decode(DashboardState.self, from: Data(contentsOf: paths.stateFile))) ?? DashboardState()
        let snapshot = await DashboardCollector.collect(paths: paths, client: client, state: &state)
        try Data(DashboardRenderer.html(snapshot).utf8).write(to: paths.output, options: .atomic)
        try? JSONEncoder().encode(state).write(to: paths.stateFile, options: .atomic)
        return paths
    }
    static func launchctl(_ args: [String]) -> Shell.Result? { try? Shell.run("/bin/launchctl", arguments: args) }
    static var domain: String { "gui/\(getuid())" }
}

struct DashboardRun: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "run", abstract: "Rebuild the page every --interval seconds (the default).")

    @Option(name: .long, help: "Folder holding downloads.json and notes.json; index.html and state.json are written here.")
    var dataDir: String = DashboardDefaults.dataDir

    @Option(name: .long, help: "Seconds between rebuilds (minimum 10).")
    var interval: Int = 60

    @Option(name: .long, help: "oMLX base URL (default http://127.0.0.1:8000).")
    var url: String?

    @Flag(name: .long, help: "Build the page once and exit.")
    var once = false

    @Flag(name: .long, help: "Open the page in the default browser after the first build.")
    var open = false

    mutating func run() async throws {
        let dir = DashboardDefaults.expand(dataDir)
        var first = true
        while true {
            let paths = try await DashboardDefaults.buildOnce(dataDir: dir, url: url)
            if first {
                print("Wrote \(paths.output.path)")
                if open { _ = try? Shell.run("/usr/bin/open", arguments: [paths.output.path]) }
                first = false
            }
            if once { return }
            try await Task.sleep(nanoseconds: UInt64(max(interval, 10)) * 1_000_000_000)
        }
    }
}

struct DashboardOpen: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "open", abstract: "Open the status page, building it first if it is missing or older than 3 minutes.")

    @Option(name: .long, help: "The dashboard's data folder.")
    var dataDir: String = DashboardDefaults.dataDir

    mutating func run() async throws {
        let dir = DashboardDefaults.expand(dataDir)
        let page = dir.appendingPathComponent("index.html")
        let modified = (try? page.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        if Date().timeIntervalSince(modified) > 180 { _ = try await DashboardDefaults.buildOnce(dataDir: dir, url: nil) }
        _ = try Shell.run("/usr/bin/open", arguments: [page.path])
        let running = DashboardDefaults.launchctl(["print", "\(DashboardDefaults.domain)/\(DashboardDefaults.label)"])?.exitCode == 0
        print("Opened \(page.path)" + (running ? "" : "\nThe page only refreshes while `tob dashboard` runs; `tob dashboard install` keeps it running in the background."))
    }
}

struct DashboardInstall: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "install", abstract: "Keep the page running in the background: a LaunchAgent that starts at login and restarts if it stops.")

    @Option(name: .long, help: "The dashboard's data folder.")
    var dataDir: String = DashboardDefaults.dataDir

    @Option(name: .long, help: "Seconds between rebuilds.")
    var interval: Int = 60

    @Option(name: .long, help: "The tob binary the agent runs (default: ~/.local/bin/tob).")
    var binary: String = "~/.local/bin/tob"

    mutating func run() throws {
        let bin = DashboardDefaults.expand(binary).path
        guard FileManager.default.isExecutableFile(atPath: bin) else { throw ValidationError("No executable tob at \(bin).") }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let plist: [String: Any] = [
            "Label": DashboardDefaults.label,
            "ProgramArguments": [bin, "dashboard", "run", "--data-dir", DashboardDefaults.expand(dataDir).path, "--interval", String(max(interval, 10))],
            "RunAtLoad": true,
            "KeepAlive": true,
            "ProcessType": "Background",
            "StandardOutPath": DashboardDefaults.log.path,
            "StandardErrorPath": DashboardDefaults.log.path,
            "EnvironmentVariables": ["PATH": "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin", "HOME": home],
        ]
        try FileManager.default.createDirectory(at: DashboardDefaults.plist.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: DashboardDefaults.plist, options: .atomic)
        _ = DashboardDefaults.launchctl(["bootout", "\(DashboardDefaults.domain)/\(DashboardDefaults.label)"])
        guard let r = DashboardDefaults.launchctl(["bootstrap", DashboardDefaults.domain, DashboardDefaults.plist.path]), r.exitCode == 0 else {
            throw ValidationError("launchctl bootstrap failed for \(DashboardDefaults.plist.path).")
        }
        print("Installed \(DashboardDefaults.label): runs \(bin) dashboard every \(max(interval, 10)) s, starts at login, restarts if it stops.")
        print("Page: \(DashboardDefaults.expand(dataDir).appendingPathComponent("index.html").path) · log: \(DashboardDefaults.log.path)")
    }
}

struct DashboardUninstall: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "uninstall", abstract: "Stop and remove the background LaunchAgent (the page and its data stay).")

    mutating func run() throws {
        _ = DashboardDefaults.launchctl(["bootout", "\(DashboardDefaults.domain)/\(DashboardDefaults.label)"])
        try? FileManager.default.removeItem(at: DashboardDefaults.plist)
        print("Removed \(DashboardDefaults.label).")
    }
}
