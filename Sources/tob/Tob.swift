import ArgumentParser
import Foundation
import TobKit

@main
struct Tob: AsyncParsableCommand {
    /// SOURCE 5 (usage-xp-1, REQ-core-41): the character claiming this
    /// invocation — `tob --as <seat> …` or `TOB_AS=<seat>`. Only a name that
    /// matches a configured character pays; humans omitting both earn nothing.
    ///
    /// The claim is intercepted from the raw argv before ASP parses (and the
    /// flag removed from the argv ASP sees), because the pay site runs after
    /// the subcommand dispatches and ASP does not hand the parsed root back
    /// from `parseAsRoot`.
    nonisolated(unsafe) static var usageClaim: String?

    /// The usage-XP pay site: called after the dispatched subcommand exits 0.
    /// Resolves the claim against the configured character roster, computes
    /// `usage:<verb>:<target>` from the parsed verb and target the paying entry
    /// point handed in, dedups against the ledger, applies the 20-row UTC-day
    /// cap, and appends the witnessed 2-XP row or the honest capped row. Every
    /// refusal is silent-for-the-command but honest: an unclaimed (human)
    /// invocation records nothing at all; an unknown claim prints one stderr
    /// line and the command's own output stays untouched.
    ///
    /// The verb and target come from the parsed ArgumentParser command
    /// structure at the paying entry point — never from a re-scan of argv — so a
    /// boolean flag in any position cannot change the keyed work item
    /// (REQ-core-41: `usage:<verb>:<target>`, one award per (seat, verb, target)).
    static func payUsageXP(verb: String, target: String, environment: [String: String] = ProcessInfo.processInfo.environment) {
        let claim = usageClaim ?? environment["TOB_AS"].map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        guard !claim.isEmpty else { return } // a human or an unnamed agent: no row
        let workItem = usageWorkItemKey(verb: verb, target: target)
        do {
            let kit = TobKit()
            let roster = try AgentStatus.characterRoster(env: environment)
            guard roster.contains(where: { $0.id == claim }) else {
                FileHandle.standardError.write(Data("usage xp: no character '\(claim)' — xp refused\n".utf8))
                return
            }
            let ledger = EvidenceLedger(env: environment["TOB_LEDGER"], home: kit.homeDirectory)
            // One locked decision (review finding 4): dedup, cap and append
            // under the ledger's flock, so a race cannot double-pay.
            _ = try ledger.recordUsageOnce(actor: claim, workItem: workItem, day: EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now()))
        } catch {
            // A ledger refusal must never fail the user's command after it
            // already succeeded; the honest line rides stderr.
            FileHandle.standardError.write(Data("usage xp: not recorded (\(error))\n".utf8))
        }
    }

    /// One paying invocation's parsed usage work item (REQ-core-41, source 5):
    /// the verb the parsed command acted with and the work item it keyed, off
    /// the parse rather than off a re-scan of argv.
    struct UsageWorkItem: Equatable {
        let verb: String
        let target: String
    }

    /// The ledger work item key for one parsed paying invocation:
    /// `usage:<verb>:<target>` — a free-text target (quest new's goal, image
    /// generate's prompt) is keyed by its stable 12-hex sha256 prefix instead of
    /// landing raw in the hash-chained ledger (review finding 7).
    static func usageWorkItemKey(verb: String, target: String) -> String {
        var key = target
        if key != "-" && looksLikeFreeText(key) {
            key = EvidenceLedger.shortHash(of: key)
        }
        return "usage:\(verb):\(key)"
    }

    /// The usage work item the parsed command structure produced for the
    /// dispatched command, or nil when it is not a paying write (reads never
    /// pay). The verb and target come off the parse — the paying entry point's
    /// ArgumentParser structure — so a boolean flag in any position cannot
    /// change the keyed work item.
    static func workItem(for command: ParsableCommand) -> UsageWorkItem? {
        if let questLog = command as? QuestLog { return Tob.UsageWorkItem(verb: "quest-log", target: questLog.id) }
        if let questNew = command as? QuestNew { return Tob.UsageWorkItem(verb: "quest-new", target: questNew.goal) }
        if let questSide = command as? QuestSide { return Tob.UsageWorkItem(verb: "quest-side", target: questSide.goal) }
        if let questSub = command as? QuestSub { return Tob.UsageWorkItem(verb: "quest-sub", target: questSub.questId) }
        if let questDone = command as? QuestDone { return Tob.UsageWorkItem(verb: "quest-done", target: questDone.id) }
        if let questSubDone = command as? QuestSubDone { return Tob.UsageWorkItem(verb: "quest-sub-done", target: questSubDone.questId) }
        if let partyCast = command as? PartyCast { return Tob.UsageWorkItem(verb: "party-cast", target: partyCast.party) }
        if command is LedgerCISync { return Tob.UsageWorkItem(verb: "ledger-ci-sync", target: "-") }
        if let imageGenerate = command as? GenerateImage { return Tob.UsageWorkItem(verb: "image-generate", target: imageGenerate.prompt.joined(separator: " ")) }
        if let image3d = command as? Image3D { return Tob.UsageWorkItem(verb: "image-3d", target: image3d.image) }
        if let voiceSpeak = command as? Speak { return Tob.UsageWorkItem(verb: "voice-speak", target: voiceSpeak.text.joined(separator: " ")) }
        if let voiceGenerate = command as? GenerateVoice { return Tob.UsageWorkItem(verb: "voice-generate", target: voiceGenerate.text.joined(separator: " ")) }
        if command is DownloadVoices { return Tob.UsageWorkItem(verb: "voice-download", target: "-") }
        if command is VaultInit { return Tob.UsageWorkItem(verb: "vault-init", target: "-") }
        if let vaultAdd = command as? VaultAdd { return Tob.UsageWorkItem(verb: "vault-add", target: vaultAdd.args.first ?? "-") }
        if let vaultNew = command as? VaultNew { return Tob.UsageWorkItem(verb: "vault-new", target: vaultNew.folder) }
        if command is VaultIndex { return Tob.UsageWorkItem(verb: "vault-index", target: "-") }
        if let vaultSync = command as? VaultSyncCommand { return Tob.UsageWorkItem(verb: "vault-sync", target: vaultSync.args.first ?? "-") }
        if command is VaultPushCommand { return Tob.UsageWorkItem(verb: "vault-push", target: "-") }
        if let agentSend = command as? AgentSend { return Tob.UsageWorkItem(verb: "agent-send", target: agentSend.text) }
        if command is AgentStop { return Tob.UsageWorkItem(verb: "agent-stop", target: "-") }
        if let agentDoQuest = command as? AgentDoQuest { return Tob.UsageWorkItem(verb: "agent-do", target: agentDoQuest.quest) }
        return nil
    }

    /// Whether a target token is free text rather than a stable id: ids are
    /// short (q-1, main-duo, a sha) — anything long or spaced is prose (quest
    /// new's goal, image generate's prompt).
    static func looksLikeFreeText(_ token: String) -> Bool {
        token.count > 64 || token.contains(" ")
    }

    /// Extract the root-position usage claim (review finding 6): scan only
    /// the leading option tokens — the scan stops at the first non-flag token
    /// (the verb), so a literal --as inside a prompt, an option value or after
    /// `--` is never swallowed as a claim. Returns the claim (nil when absent)
    /// and the argv without the flag pair. Static and pure so tests hit the
    /// real entry point.
    static func interceptUsageClaim(_ arguments: [String]) -> (claim: String?, rest: [String]) {
        var rest = arguments
        var index = 0
        while index < rest.count {
            let token = rest[index]
            if token == "--as", index + 1 < rest.count {
                let claim = rest[index + 1]
                rest.removeSubrange(index...(index + 1))
                return (claim, rest)
            }
            if token.hasPrefix("--as=") {
                let claim = String(token.dropFirst("--as=".count))
                rest.remove(at: index)
                return (claim, rest)
            }
            if !token.hasPrefix("-") { break } // the verb: root options end here
            index += 1
        }
        return (nil, rest)
    }

    static func main() async {
        let argv = Array(CommandLine.arguments.dropFirst())
        let (claim, arguments) = interceptUsageClaim(argv)
        usageClaim = claim
        do {
            let command = try Tob.parseAsRoot(arguments)
            var runnable = command
            if var asyncCommand = runnable as? AsyncParsableCommand {
                try await asyncCommand.run()
            } else {
                try runnable.run()
            }
            if let workItem = Tob.workItem(for: runnable) {
                Tob.payUsageXP(verb: workItem.verb, target: workItem.target, environment: ProcessInfo.processInfo.environment)
            }
        } catch {
            // ASP's own error path: message rendering, clean exits, exit codes.
            Tob.exit(withError: error)
        }
    }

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
        version: TobKit.version,
        subcommands: [
            Env.self,
            Projects.self,
            Status.self,
            Doctor.self,
            VaultCommand.self,
            State.self,
            Log.self,
            Context.self,
            QuestCommand.self,
            Guide.self,
            Image.self,
            Voice.self,
            Hc.self,
            Harness.self,
            SeatCommand.self,
            Omlx.self,
            Dashboard.self,
            Agent.self,
            AgentCouncil.self,
            Party.self,
            Ledger.self,
            Onboard.self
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
        print("vault:     \(kit.vaultRoot.path)")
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

    @Option(name: .shortAndLong, help: "Project root (default: the current directory).")
    var root: String?

    // Test seams: real-path tests point these at executables that cannot be
    // launched (or at fake zero-exit children) without touching the machine's
    // real chough/specsync. nil keeps the canonical TobKit resolution.
    var choughExecutableOverride: String?
    var specsyncExecutableOverride: String?

    mutating func run() async throws {
        let kit = TobKit()
        let rootURL = root.map { URL(fileURLWithPath: $0) }
            ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)

        // Fail fast before any child process is launched (TOB-6): a missing
        // root is the failure, and naming it plainly is the whole report.
        guard FileManager.default.fileExists(atPath: rootURL.path) else {
            FileHandle.standardError.write(Data("tob doctor: no such project root at \(rootURL.path)\n".utf8))
            throw ExitCode(1)
        }

        let chough = ChoughClient(executable: choughExecutableOverride ?? kit.choughBinary, root: rootURL)
        let specsync = SpecSyncClient(executable: specsyncExecutableOverride ?? kit.specsyncBinary, root: rootURL)

        print("═══ Tob doctor — \(rootURL.lastPathComponent) ═══")
        print()
        var failures: [TobFailure] = []

        // chough status
        print("— chough status —")
        do {
            let result = try chough.status()
            renderChoughStatus(result, indent: "")
            if TobKit.choughStatusFailed(result) {
                failures.append(TobFailure(failed: "chough status", subject: rootURL.path, exitCode: result.exitCode, nextAction: "run 'chough status' in \(rootURL.path) and fix the failure"))
            }
        } catch {
            print("(chough unavailable: \(error))")
            failures.append(TobFailure(failed: "chough binary", subject: chough.executable, nextAction: "install or repair the binary at \(chough.executable)"))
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
                failures.append(TobFailure(failed: "specsync check", subject: rootURL.path, exitCode: result.exitCode, nextAction: "run 'specsync check' in \(rootURL.path) and fix the failure"))
            }
        } catch {
            print("(specsync unavailable: \(error))")
            failures.append(TobFailure(failed: "specsync binary", subject: specsync.executable, nextAction: "install or repair the binary at \(specsync.executable)"))
        }

        print()
        if !failures.isEmpty {
            for failure in failures {
                print("✗ \(failure.message)")
            }
            throw ExitCode(1)
        }
        print()
        print("═══ doctor complete ═══")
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

        // Scan the root (bounded depth) for project markers instead of a hardcoded
        // machine-specific list: a stranger's Mac has different projects.
        let scanned = ProjectScan.find(root: rootURL)
        let found: [DiscoveredProject] = scanned.compactMap { project in
            let item = project.url
            guard item.path != rootURL.path else { return nil }
            let m = project.markers
            let kind = m.contains("Cargo.toml") ? "rust" : (m.contains("Package.swift") ? "swift-package" : "other")
            return DiscoveredProject(
                name: item.lastPathComponent,
                path: item,
                kind: kind,
                hasPackageSwift: m.contains("Package.swift"),
                hasChough: m.contains(".chough"),
                hasSpecSync: m.contains(".specsync")
            )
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
        // Same discovery as `tob projects` — ONE shared bounded scan (REQ-core-10):
        // depth cap 4, entry cap 2000, truncation on stderr, from TobKit.
        let rootURL = kit.homeDirectory.appendingPathComponent("Development", isDirectory: true)
        let scanned = ProjectScan.find(root: rootURL, markers: [".chough", ".specsync"])
        let projects: [URL] = scanned.map(\.url)

        print("📋 Workspace status")
        var failures: [TobFailure] = []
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
                    if TobKit.choughStatusFailed(result) {
                        failures.append(TobFailure(failed: "chough status", subject: url.path, exitCode: result.exitCode, nextAction: "run 'chough status' in \(url.path) and fix the failure"))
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
                        failures.append(TobFailure(failed: "specsync check", subject: url.path, exitCode: result.exitCode, nextAction: "run 'specsync check' in \(url.path) and fix the failure"))
                    }
                } catch {
                    print("(specsync unavailable: \(error))")
                }
            }
            if !hasChough && !hasSpec {
                print("  (no chough or specsync records)")
            }
        }
        if !failures.isEmpty {
            for failure in failures {
                print("✗ \(failure.message)")
            }
            throw ExitCode(1)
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
        subcommands: [Show.self, Remember.self, Recall.self, ListDomains.self],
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
        print("— vault (\(kit.vaultRoot.lastPathComponent)) —")
        let vaultRoot = Vault.resolvedRoot(kit.vaultRoot)
        if fm.fileExists(atPath: Vault.agentsDirectory(root: vaultRoot).path) {
            let recent = Vault.recentNotes(root: vaultRoot, limit: 5)
            if recent.isEmpty {
                print("  (no notes)")
            } else {
                for url in recent {
                    print("  • \(Vault.relativePath(of: url, root: vaultRoot))")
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
        subcommands: [GenerateImage.self, ListModels.self, Image3D.self, StatusImage.self]
    )
}

/// `tob image generate <prompt>` — generate an image via Python/diffusers.
struct GenerateImage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Generate an image from a prompt (Python/diffusers shell-out or local ComfyUI)."
    )

    @Argument(help: "Image prompt (multi-word input is joined automatically).")
    var prompt: [String]

    @Option(name: .shortAndLong, help: "Model name (sd15, sdxl, sdxl-turbo, flux-schnell, flux-dev, qwen-image, qwen-image-2.1; see `tob image list-models`).")
    var model: String?

    @Option(name: .shortAndLong, help: "Output directory (default ~/Pictures/TOB/image).")
    var out: String?

    @Option(name: .shortAndLong, help: "Backend: diffusers (Python/diffusers shell-out; default behaviour unchanged) or comfyui (local ComfyUI server). Default: diffusers.")
    var backend: ComfyUIBackend?

    @Option(name: .long, help: "ComfyUI server base URL (default: http://127.0.0.1:8188).")
    var server: String?

    @Option(name: .shortAndLong, help: "Timeout in seconds for the comfyui backend wait (default: 1800); the diffusers backend has no timeout.")
    var timeout: Int?

    @Option(name: .shortAndLong, help: "Seed for the sampler (default: random; forwarded to the backend only when given).")
    var seed: Int?

    mutating func run() async throws {
        let kit = TobKit()
        let fm = FileManager.default
        let outDir = out.map { URL(fileURLWithPath: $0) }
            ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/image", isDirectory: true)
        try fm.createDirectory(at: outDir, withIntermediateDirectories: true, attributes: nil)

        let promptValue = prompt.joined(separator: " ")
        let script = kit.tobWorkspace.appendingPathComponent("tools/image-gen.py", isDirectory: false)

        if backend == .comfyui {
            try await runComfyUIImageGeneration(prompt: promptValue, model: model, outDir: outDir, seed: seed, server: server, timeout: timeout)
        } else if fm.fileExists(atPath: script.path) {
            var args: [String] = [promptValue]
            if let model { args += ["--model", model] }
            if let seed { args += ["--seed", "\(seed)"] }
            args += ["--out", outDir.path]
            // Resolve python3 from the local image venv when present, else from PATH.
            // SIGTERM/SIGINT are forwarded to the child so a cancel that reaches the
            // command stops the generation (REQ-core-33); the child decides how it
            // dies, and the parent maps the signal exit below.
            let pythonPath = TobKit.ImageBackend.resolvePython()
            let run = try Shell.runForwardingSignals(executable: pythonPath, arguments: [script.path] + args)
            if run.process.terminationReason == .uncaughtSignal {
                let signum = Int(run.process.terminationStatus)
                FileHandle.standardError.write(Data("[tob image] generation stopped by \(Shell.signalName(Int32(signum))) (forwarded to image-gen.py)\n".utf8))
                throw ExitCode(Int32(128 + signum))
            }
            if run.forwardedSignum != 0 {
                // A signal reached the command while the child ran, so the
                // command exits 128 + signum with one plain line naming the
                // signal (REQ-core-33), whatever the child did with it.
                let signum = Int(run.forwardedSignum)
                FileHandle.standardError.write(Data("[tob image] generation stopped by \(Shell.signalName(run.forwardedSignum)) (forwarded to image-gen.py)\n".utf8))
                throw ExitCode(Int32(128 + signum))
            }
            if run.process.terminationStatus != 0 {
                print("image-gen.py exited with status \(run.process.terminationStatus) using \(pythonPath)")
            }
            throw ExitCode(run.process.terminationStatus)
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

    /// `tob image generate --backend comfyui` — drive the local ComfyUI text-to-image workflow.
    private func runComfyUIImageGeneration(prompt: String, model: String?, outDir: URL, seed: Int?, server: String?, timeout: Int?) async throws {
        guard let baseURL = ComfyUIClient.baseURLOrNil(from: server) else {
            // An unparseable `--server` is a usage error, never a silent fallback to the default.
            FileHandle.standardError.write(Data("[tob image] invalid --server: \(server ?? "")\n".utf8))
            throw ExitCode(1)
        }
        let client = ComfyUIClient(baseURL: baseURL)
        do {
            _ = try await client.systemStats()
        } catch {
            // Failure diagnostics go to stderr; stdout carries data only
            // (quest q-6-5 follow-up, tob#40 block — REQ-core-29's general SHALL).
            FileHandle.standardError.write(Data("\(ComfyUIClient.unavailableMessage(baseURL: baseURL))\n".utf8))
            throw ExitCode(1)
        }
        let modelValue = model ?? "sdxl"
        let nodes: [String: ComfyUIWorkflowNode]
        do {
            nodes = try ComfyUIWorkflow.textToImage(model: modelValue, prompt: prompt, negative: "", seed: seed, filenamePrefix: "tob/image")
        } catch let error as ComfyUIWorkflowError {
            FileHandle.standardError.write(Data("[tob image] \(error)\n".utf8))
            throw ExitCode(1)
        }
        let saveNodeId = try ComfyUIWorkflow.saveNodeId(ofClassType: "SaveImage", in: nodes)
        // Arm the signal watch around the queue+wait: a SIGTERM/SIGINT on the command is
        // recorded (and, for the child, forwarded) so the wait can stop the own job and exit
        // 128+signum (REQ-core-35). Disarmed on every exit path.
        let watchToken = SignalWatch.arm()
        defer { watchToken.disarm() }
        let queue = try await client.queuePrompt(workflow: nodes, clientId: "tob")
        if let nodeErrors = queue.nodeErrors, !nodeErrors.isEmpty {
            for (nodeId, error) in nodeErrors.sorted(by: { $0.key < $1.key }) {
                let reason = error.errors?.first
                FileHandle.standardError.write(Data("[tob image] ComfyUI rejected the workflow: node \(nodeId) (\(error.classType ?? "?")) — \(reason?.message ?? "unknown error")\n".utf8))
            }
            throw ExitCode(1)
        }
        guard let promptId = queue.promptId else {
            FileHandle.standardError.write(Data("[tob image] ComfyUI queue reply had no prompt id\n".utf8))
            throw ExitCode(1)
        }
        let entry: ComfyUIHistoryEntry
        do {
            entry = try await client.waitForPrompt(
                promptId: promptId,
                timeoutSeconds: max(timeout ?? 1800, 1),
                onProgress: { elapsed in
                    print("[tob image] waiting for ComfyUI… \(Int(elapsed.rounded(.toNearestOrAwayFromZero)))s elapsed")
                },
                clientId: "tob",
                shouldStop: { watchToken.current() != 0 }
            )
        } catch let error as ComfyUIClient.ComfyUIClientError {
            // One plain line naming the next action, then exit; never a bare ArgumentParser error.
            switch error {
            case .cancelled(_, let note):
                // The command was signalled: one plain line naming the signal and the stop
                // outcome, then 128+signum (130 for SIGINT, 143 for SIGTERM).
                let signum = watchToken.current()
                FileHandle.standardError.write(Data("[tob image] cancelled by \(Shell.signalName(signum)); \(note ?? "ComfyUI job \(promptId) stop unknown")\n".utf8))
                throw ExitCode(Int32(128 + signum))
            case .timedOut(_, let note):
                // The existing line, extended with the stop outcome; still exit 1.
                let line = "[tob image] timed out after \(max(timeout ?? 1800, 1)) seconds waiting for ComfyUI" + (note.map { "; \($0)" } ?? "")
                FileHandle.standardError.write(Data("\(line).\n".utf8))
                throw ExitCode(1)
            case .unreachable(let url):
                FileHandle.standardError.write(Data("ComfyUI isn't running at \(url); start it in the comfyui terminal\n".utf8))
                throw ExitCode(1)
            case .httpError(let code, let body):
                FileHandle.standardError.write(Data("ComfyUI returned HTTP \(code): \(body)\n".utf8))
                throw ExitCode(1)
            }
        } catch {
            FileHandle.standardError.write(Data("[tob image] timed out after \(max(timeout ?? 1800, 1)) seconds waiting for ComfyUI.\n".utf8))
            throw ExitCode(1)
        }
        // The wait is over: the watch's job (stop the own job on a signal) is done, so a signal
        // in the save phase gets the pre-change default behaviour.
        watchToken.disarm()
        let state = comfyHistoryState(for: entry)
        guard state == .success else {
            if state == .failed {
                let reason = comfyFailureReason(for: entry.status?.messages) ?? "unknown error"
                print("[tob image] ComfyUI job failed: \(reason)")
            }
            throw ExitCode(1)
        }
        guard let saved = comfySavedImageOutput(in: entry, saveNodeId: saveNodeId), let filename = saved.filename, let subfolder = saved.subfolder else {
            FileHandle.standardError.write(Data("[tob image] ComfyUI reported no saved image.\n".utf8))
            throw ExitCode(1)
        }
        let data = try await client.downloadOutput(filename: filename, subfolder: subfolder, type: saved.type ?? "output")
        let destination = outDir.appendingPathComponent(TobKit.comfyImageFilename(forPrompt: prompt, date: Date()), isDirectory: false)
        try data.write(to: destination)
        print("[tob image] saved: \(destination.path)")
    }
}

/// `tob image status` — report on the local ComfyUI server.
struct StatusImage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show whether the local ComfyUI server is up, and a short summary of it."
    )

    @Option(name: .long, help: "ComfyUI server base URL (default: http://127.0.0.1:8188).")
    var server: String?

    @Flag(help: "Print one compact sorted-key JSON object instead of the text summary.")
    var json: Bool = false

    mutating func run() async throws {
        guard let baseURL = ComfyUIClient.baseURLOrNil(from: server) else {
            // An unparseable `--server` is a usage error, never a silent fallback to the default.
            FileHandle.standardError.write(Data("[tob image] invalid --server: \(server ?? "")\n".utf8))
            throw ExitCode(1)
        }
        let client = ComfyUIClient(baseURL: baseURL)
        let stats: ComfyUISystemStats?
        do {
            stats = try await client.fetchSystemStats()
        } catch {
            if json {
                let report = ComfyUIStatusReport(server: ComfyUIClient.baseURLString(base: baseURL), up: false, version: nil, device: nil)
                if let data = try? ComfyUIStatusReport.encode(report), let printed = String(data: data, encoding: .utf8) {
                    print(printed)
                }
            } else {
                // Failure diagnostics go to stderr; stdout carries data only
                // (quest q-6-5 follow-up, tob#40 block — REQ-core-29's general SHALL).
                FileHandle.standardError.write(Data("\(ComfyUIClient.unavailableMessage(baseURL: baseURL))\n".utf8))
            }
            throw ExitCode(1)
        }
        let report = ComfyUIStatusReport.comfyStatusReport(baseURL: baseURL, stats: stats)
        if json {
            let data = try ComfyUIStatusReport.encode(report)
            if let printed = String(data: data, encoding: .utf8) {
                print(printed)
            }
            return
        }
        print("ComfyUI is up at \(baseURL.absoluteString)")
        if let version = report.version {
            print("  version: \(version)")
        }
        if let deviceEntry = stats?.devices?.first {
            var deviceLine = "  device: \(deviceEntry.name ?? "-")"
            if let vramBytes = deviceEntry.vramBytes, vramBytes > 0 {
                deviceLine += " (\(Int((vramBytes / Double(1073741824)).rounded())) GB VRAM)"
            }
            print(deviceLine)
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


// MARK: - harness

/** 
 Drive agent harnesses through the conductor-facing `Harness` trait.

 The `herdr` backend shells out to Herdr Core (`hc`); this is the herdr-only
 backend slice (docs/DESIGN-harness-layer.md §3.1, REQ-core-24).
 */
struct Harness: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "harness",
        abstract: "Drive agent harnesses through the conductor-facing harness trait (Herdr Core backend here).",
        discussion: """
        The conductor-facing trait (`Harness`) has six operations — spawn, send,
        read, wait, ls, kill — implemented here by the `herdr` backend, which
        shells out to Herdr Core (`hc`).
        """,
        subcommands: [
            HarnessRun.self
        ]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

struct HarnessRun: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "run", abstract: "Run one seat's task through the harness backend (herdr, rune).")

    @Argument(help: "Seat name, e.g. flint-worker.")
    var seat: String

    @Argument(help: "Task text.")
    var task: String

    @Option(name: .long, help: "Project working directory for the terminal (default: the current directory).")
    var cwd: String?

    @Option(name: .long, help: "Bound on the wait after the launch (seconds).")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let home = SeatConfig.homeDirectory
        let resolved: Seat
        do {
            resolved = try SeatConfig.resolve(name: seat, inHome: home)
        } catch let error as SeatError {
            FileHandle.standardError.write(Data("harness run: seat \(seat) refused: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("harness run: seat resolution failed: \(error)\n".utf8))
            throw ExitCode(1)
        }

        let cwdURL = cwd.map { URL(fileURLWithPath: $0) } ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        switch resolved.harness {
        case "herdr":
            let harness = HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: ProcessInfo.processInfo.environment)
            let (sessionID, turn) = try harness.spawn(
                name: resolved.template ?? resolved.name,
                task: task,
                cwd: cwdURL,
                options: HarnessSpawnOptions(background: true, timeout: timeout, template: resolved.template)
            )
            let outcome = try harness.wait(turn, timeout: timeout)
            switch outcome {
            case .done:
                print("\(sessionID) done")
            case .blocked:
                print("\(sessionID) blocked")
                throw ExitCode(9)
            case .error(let reason):
                print("harness run: \(sessionID) error: \(reason)")
                throw ExitCode(1)
            case .message(let text):
                print("\(sessionID) message: \(text)")
            case .noTurn:
                print("\(sessionID) no turn")
            case .unobserved:
                print("\(sessionID) unobserved")
            }
        case "rune", "rune-shell":
            let harness = RuneHarness()
            let (sessionID, turn) = try harness.spawn(
                name: resolved.template ?? resolved.name,
                task: task,
                cwd: cwdURL,
                options: HarnessSpawnOptions(background: true, timeout: timeout, template: resolved.template)
            )
            let outcome = try harness.wait(turn, timeout: timeout)
            switch outcome {
            case .done:
                print("\(sessionID) done")
            case .blocked:
                print("\(sessionID) blocked")
                throw ExitCode(9)
            case .error(let reason):
                print("harness run: \(sessionID) error: \(reason)")
                throw ExitCode(1)
            case .message(let text):
                print("\(sessionID) message: \(text)")
            case .noTurn:
                print("\(sessionID) no turn")
            case .unobserved:
                print("\(sessionID) unobserved")
            }
        default:
            FileHandle.standardError.write(Data("harness run: seat \(resolved.name) binds harness \(resolved.harness), which is not implemented yet (herdr, rune)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: - seat

/**
 Seats: the conductor-facing seat noun — agent runtime + model + provider +
 harness binding, resolved from the user config by explicit binding only.
 */
struct SeatCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "seat",
        abstract: "Seats: agent runtime + model + provider + harness bindings from the user config.",
        discussion: """
        A seat lives in `~/.config/tob/tob.toml` under `[seats.<name>]` with the
        fields `runtime`, `model`, `provider`, `harness`, `template` and the
        optional `role`. Resolution is by explicit binding only — no environment
        variable and no global pointer. Unknown seat, harness or provider names
        refuse with a plain non-zero message.
        """,
        subcommands: [
            SeatList.self,
            SeatShow.self
        ]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

struct SeatList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List configured seats, or a plain empty-state line.")

    mutating func run() throws {
        let home = SeatConfig.homeDirectory
        let seats: [Seat]
        do {
            seats = try SeatConfig.seats(inHome: home)
        } catch {
            seats = []
        }
        if seats.isEmpty {
            print("no seats configured at \(home.path)/tob.toml")
            return
        }
        for seat in seats {
            print("\(seat.name)  runtime: \(seat.runtime ?? "-")  template: \(seat.template ?? "-")  model: \(seat.model ?? "-")  provider: \(seat.provider ?? "-")  harness: \(seat.harness)")
        }
    }
}

struct SeatShow: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "show", abstract: "Resolve one seat by name; refuse unknown or incomplete seats plainly.")

    @Argument(help: "Seat name, e.g. flint-worker.")
    var name: String

    mutating func run() throws {
        let home = SeatConfig.homeDirectory
        let seat: Seat
        do {
            seat = try SeatConfig.resolve(name: name, inHome: home)
        } catch let error as SeatError {
            FileHandle.standardError.write(Data("seat show: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("seat show: seat resolution failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
        print("\(seat.name)  runtime: \(seat.runtime ?? "-")  template: \(seat.template ?? "-")  model: \(seat.model ?? "-")  provider: \(seat.provider ?? "-")  harness: \(seat.harness)")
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
// MARK: - agent

/**
 * Character panels for the local agent team (design §5, quest q-18).
 *
 * `tob agent status` renders the character panel: one line per seated
 * character (name, level, xp bar, party) computed read-only from the scorecard
 * evidence and the quest store. `--panel <name>` renders the full sheet;
 * `--json` prints one sorted-key JSON object for agents; `--ascii` forces the
 * plain-ASCII fallback. Read-only: no ledger, no character state writes.
 */
struct Agent: AsyncParsableCommand {
    /// The agent seat/character name — the documented name-first shape
    /// (`tob agent <name> status | send | stop | do quest`); nil renders the
    /// roster (`tob agent status`).
    @Argument(help: "The agent seat/character name; omit for the roster view (name-first: tob agent <name> status | send | stop | do quest).")
    var seatName: String?

    static let configuration = CommandConfiguration(
        commandName: "agent",
        abstract: "Seated agent driving (name-first: tob agent <name> status | send | stop | do quest) and the character panel roster (tob agent status).",
        subcommands: [AgentStatus.self, AgentSend.self, AgentStop.self, AgentDo.self, AgentCouncil.self]
    )

    /// No subcommand dispatched: the optional seat positional above consumed
    /// the leading token, so a bare (`tob agent`) or verb-led (`tob agent status`)
    /// invocation lands here and renders the roster unless the consumed token
    /// named a configured seat.
    mutating func run() async throws {
        // Verb-first driving forms are refused: the documented shape is
        // name-first (`tob agent <name> status | send | stop | do quest`).
        if let seatName, ["send", "stop", "do"].contains(seatName) {
            FileHandle.standardError.write(Data("agent: unknown command '\(seatName)' — the documented shape is name-first: tob agent <name> status | send | stop | do quest\n".utf8))
            FileHandle.standardError.write(Data("Usage: tob agent <name> status | send | stop | do quest\n".utf8))
            throw ExitCode(1)
        }
        let roster = try AgentStatus.characterRoster(env: ProcessInfo.processInfo.environment)
        let resolvedSeat = seatName.flatMap { name in roster.first { $0.id == name } }
        let text = try await AgentStatus.render(
            env: ProcessInfo.processInfo.environment,
            seatName: resolvedSeat?.id,
            panel: nil,
            scorecard: [],
            json: false,
            ascii: false,
            profile: nil
        )
        print(text)
    }
}

struct AgentStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "status", abstract: "Render the character panel for the seated agents (tob agent <name> status for one seat; tob agent status for the roster).")

    @ParentCommand var parent: Agent

    @Option(name: .shortAndLong, help: "Character panel to render (any configured seat name).")
    var panel: String?

    @Option(name: .long, help: "Scorecard JSONL path (repeatable; default ~/Development/_tob/docs/evidence/flint-scores.jsonl).")
    var scorecard: [String] = []

    @Flag(name: .long, help: "Print one sorted-key JSON object instead of the text panel.")
    var json: Bool = false

    @Flag(name: .long, help: "Print the plain ASCII fallback (no emoji, +,-,| edges, #/. bars).")
    var ascii: Bool = false

    @Option(name: .long, help: "Profile markdown path: the character_config: front-matter block (level curve, base; award values are fixed in the binary) drives the computation.")
    var profile: String?

    mutating func run() async throws {
        let text = try await Self.render(
            env: ProcessInfo.processInfo.environment,
            seatName: parent.seatName,
            panel: panel,
            scorecard: scorecard,
            json: json,
            ascii: ascii,
            profile: profile
        )
        print(text)
    }

    /// Renders the character panel for one seat, or the whole roster when no
    /// seat was named: the single implementation behind the name-first driving
    /// shape (`tob agent <name> status`) and the roster view (`tob agent status`,
    /// the bare parent view).
    static func render(env: [String: String], seatName: String?, panel: String?, scorecard: [String], json: Bool, ascii: Bool, profile: String?) async throws -> String {
        let kit = TobKit()
        var scorecardPaths: [URL] = []
        if scorecard.isEmpty {
            scorecardPaths.append(kit.tobWorkspace.appendingPathComponent("docs/evidence/flint-scores.jsonl", isDirectory: false))
        }
        for raw in scorecard {
            scorecardPaths.append(URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false))
        }

        // --profile (depth, design §11.1/§11.2): read the character_config:
        // block from the profile's front matter. Plain errors name the path
        // (missing/unreadable) or the bad value (invalid config).
        var config: CharacterConfig
        if let profile, !profile.isEmpty {
            let profilePath = (profile as NSString).expandingTildeInPath
            let profileURL = URL(fileURLWithPath: profilePath, isDirectory: false)
            guard FileManager.default.fileExists(atPath: profileURL.path) else {
                FileHandle.standardError.write(Data("agent status: \(CharacterError.missingProfile(profilePath).description)\n".utf8))
                throw ExitCode(1)
            }
            do {
                let contents = try String(contentsOf: profileURL, encoding: .utf8)
                let matter = try CharacterFrontMatterParser.parse(contents, path: profilePath)
                config = matter.config ?? .default
                // REQ-core-38: award sizes are fixed in the binary; the profile
                // may shape the level curve / base but never the award values.
                config = try CharacterConfig(
                    curve: config.curve,
                    base: config.base,
                    completionAward: EvidenceLedger.completionAward,
                    reviewVerdictAward: EvidenceLedger.reviewVerdictAward,
                    completionMinChough: config.completionMinChough
                )
            } catch let error as CharacterError {
                FileHandle.standardError.write(Data("agent status: \(error.description)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("agent status: \(CharacterError.unreadableProfile(profilePath).description)\n".utf8))
                throw ExitCode(1)
            }
        } else {
            config = .default
        }

        // F4 (agent-safety-2): the roster resolves FIRST; the default scorecard
        // under the tob workspace is a bonus, not a requirement — a fresh machine
        // with no default scorecard renders the roster with an empty state and
        // exits 0 (an explicitly-passed --scorecard that is unreadable still fails).
        let roster = try Self.characterRoster(env: ProcessInfo.processInfo.environment)
        var groups: [CharacterScorecardGroup] = []
        for path in scorecardPaths {
            let rows: [ScorecardRow]
            do {
                rows = try CharacterEvidence.loadScorecardRows(from: path)
            } catch let error as CharacterError {
                if scorecard.isEmpty && path == scorecardPaths.first && !FileManager.default.fileExists(atPath: path.path) {
                    continue
                }
                FileHandle.standardError.write(Data("agent status: \(error.description)\n".utf8))
                throw ExitCode(1)
            } catch {
                if scorecard.isEmpty && path == scorecardPaths.first && !FileManager.default.fileExists(atPath: path.path) {
                    continue
                }
                FileHandle.standardError.write(Data("agent status: scorecard unreadable at \(path.path) (check the file is JSONL, or pass --scorecard <path>)\n".utf8))
                throw ExitCode(1)
            }
            groups.append(CharacterScorecardGroup(characterId: Self.characterId(forScorecardPath: path.path), scorecardPath: path.path, rows: rows))
        }

        // The evidence ledger (design §6; the ledger first slice of party-cast-1's
        // XP kinds from real records): read the append-only hash chain the award
        // and evidence events live in, so the panel computes XP per actor from the
        // award values and not only from the scorecard proxy rows.
        var ledgerEvents: [EvidenceLedgerEvent] = []
        var ledgerVerified = false
        let ledgerURL = EvidenceLedger.eventsURL(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        // F5 (agent-safety-2): the panel verifies the ledger the same way
        // `tob ledger verify` does; a missing or torn ledger is an honest
        // unverified state, never an exit-1 (the roster still renders).
        // Load and verify fail SEPARATELY: a tampered chain must not erase the
        // events from the panel — the rows stay visible next to the honest
        // "unverified" marker (a missing or unreadable ledger still renders as
        // zero rows). F5's intent is "unverified", not "absent".
        do {
            let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
            ledgerEvents = try ledger.loadEvents()
            do {
                _ = try ledger.verify()
                ledgerVerified = true
            } catch {
                ledgerVerified = false
            }
        } catch {
            ledgerEvents = []
            ledgerVerified = false
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let resolvedPanel: String? = seatName ?? panel
        if let resolvedPanel, !resolvedPanel.isEmpty {
            let character = roster.first { $0.id == resolvedPanel }
            if character == nil {
                FileHandle.standardError.write(Data("agent status: \(CharacterError.unknownPanel(resolvedPanel).description)\n".utf8))
                throw ExitCode(1)
            }
            let target = character!
            // REQ-core-27: when the terminal is not UTF-8, degrade to plain
            // ASCII (the --ascii flag forces it either way).
            let useAscii = ascii || !Self.localeIsUTF8(ProcessInfo.processInfo.environment)
            let group = groups.first { $0.characterId == target.id }
            let rows = group?.rows ?? []
            var source = CharacterSource(scorecardPath: group?.scorecardPath ?? "", rowCount: rows.count)
            if !ledgerEvents.isEmpty {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: ledgerEvents.count, ledgerVerified: ledgerVerified)
            } else if ledgerVerified {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: 0, ledgerVerified: true)
            }
            let state = CharacterCompute.state(character: target, rows: rows, source: source, config: config, ledgerEvents: ledgerEvents)
            let party = Self.party(for: target, roster: roster, questRoot: Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory))
            let log = Self.log(for: rows, ledgerEvents: ledgerEvents, actor: target.seat)
            let storeRoot = CharacterEvidence.characterStoreRoot(env: ProcessInfo.processInfo.environment["TOB_CHARACTERS"], home: kit.homeDirectory)
            var stale = false
            if let stored = CharacterEvidence.loadStoredBlock(root: storeRoot, characterId: target.id) {
                stale = stored.differsFrom(state)
                if !stale, let computed = stored.computed, let computedDate = CharacterMath.date(fromISO: computed), let newest = CharacterMath.newestEvidenceDate(rows) {
                    if computedDate < newest { stale = true }
                }
            }
            if json {
                let entry = CharacterPanelJSONEntry(
                    name: state.name,
                    modelId: target.modelId,
                    level: state.level,
                    xp: state.xp,
                    xpNext: state.xpNext,
                    skills: state.skills,
                    stats: state.stats,
                    tasksCompleted: state.tasksCompleted,
                    tasksCompletedProvenance: state.tasksCompletedProvenance,
                    party: party.questId ?? "none",
                    sources: state.sources,
                    computedAt: state.computedAt
                )
                let payload = CharacterPanelJSON(characters: [entry])
                if let data = try? encoder.encode(payload), let printed = String(data: data, encoding: .utf8) {
                    return printed
                } else {
                    throw ExitCode(1)
                }
            }
            return CharacterPanelRenderer.panelLines(for: state, party: party, log: log, ascii: useAscii, stale: stale).joined(separator: "\n")
        }

        // Roster mode: one line per seated character, plus the computed sources.
        // An honest empty roster (agent-safety-1 scope 2): no seats are configured,
        // so print the pointer to the one seats file and exit 0 — never a built-in
        // example roster.
        if roster.isEmpty {
            return "no seats configured at \(SeatsConfig.homeDirectory.path)/tob.toml — the one seats file (override with TOB_SEATS); no characters are configured, so no panel renders"
        }
        let rosterAscii = ascii || !Self.localeIsUTF8(ProcessInfo.processInfo.environment)
        var entries: [(character: Character, state: CharacterState, party: CharacterPartyLine)] = []
        for character in roster.sorted(by: { $0.id < $1.id }) {
            let group = groups.first { $0.characterId == character.id }
            let rows = group?.rows ?? []
            var source = CharacterSource(scorecardPath: group?.scorecardPath ?? "", rowCount: rows.count)
            if !ledgerEvents.isEmpty {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: ledgerEvents.count, ledgerVerified: ledgerVerified)
            } else if ledgerVerified {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: 0, ledgerVerified: true)
            }
            let state = CharacterCompute.state(character: character, rows: rows, source: source, config: config, ledgerEvents: ledgerEvents)
            let party = Self.party(for: character, roster: roster, questRoot: Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory))
            entries.append((character, state, party))
        }
        if json {
            // Additive section: when oMLX or hc is unreachable the panels still
            // render; the DPS section is skipped with a stderr note (read-only
            // command must not fail because a sampler backend is down).
            let partyDpsReport = try? await Self.partyDpsStatusReport()
            if partyDpsReport == nil {
                FileHandle.standardError.write(Data("tob agent status: party DPS unavailable (oMLX or hc unreachable) — rendering panels only\n".utf8))
            }
            let payload = CharacterPanelJSON(characters: entries.map { entry -> CharacterPanelJSONEntry in
                CharacterPanelJSONEntry(
                    name: entry.state.name,
                    modelId: entry.character.modelId,
                    level: entry.state.level,
                    xp: entry.state.xp,
                    xpNext: entry.state.xpNext,
                    skills: entry.state.skills,
                    stats: entry.state.stats,
                    tasksCompleted: entry.state.tasksCompleted,
                    tasksCompletedProvenance: entry.state.tasksCompletedProvenance,
                    party: entry.party.questId ?? "none",
                    sources: entry.state.sources,
                    computedAt: entry.state.computedAt
                )
            }, dps: partyDpsReport?.dps)
            if let data = try? encoder.encode(payload), let printed = String(data: data, encoding: .utf8) {
                return printed
            } else {
                throw ExitCode(1)
            }
        }
        var text = ""
        for entry in entries {
            let line = CharacterPanelRenderer.rosterLine(for: entry.state)
            text += (rosterAscii ? CharacterPanelRenderer.asciiify(line) : line) + "\n"
        }
        if let first = entries.first {
            let source = first.state.sources
            let computedLine = "computed from \(source.scorecardPath) (\(source.rowCount) rows)"
            if let ledgerPath = source.ledgerPath, let ledgerRowCount = source.ledgerRowCount, ledgerRowCount > 0 {
                // REQ-core-38: the ledger is an award source. F5: the panel RUNS
                // the same verify `tob ledger verify` runs (hash chain verified /
                // unverified); the artifact cross-check wording stays — verify
                // passing is the hash chain, not proof the evidence is true.
                // SOURCE 2 (witnessed-turn rule): witnessed vs unwitnessed rows in
                // plain words. SOURCE 5 (usage-xp-1): capped usage rows are their
                // own plain word — an unwitnessed usage row is the day-cap row,
                // not a witnessed-turn miss.
                let witnessedCount = ledgerEvents.filter { $0.witnessed }.count
                let cappedUsageCount = ledgerEvents.filter { !$0.witnessed && $0.kind == "usage" }.count
                let unwitnessedCount = ledgerEvents.count - witnessedCount - cappedUsageCount
                var ledgerLine = "computed from \(source.scorecardPath) (\(source.rowCount) rows) · ledger: \(ledgerPath) (\(ledgerRowCount) rows) · witnessed \(witnessedCount) · unwitnessed \(unwitnessedCount)"
                if cappedUsageCount > 0 { ledgerLine += " · capped \(cappedUsageCount)" }
                let verifyWord = (source.ledgerVerified == true) ? "hash chain verified" : "unverified"
                let line = ledgerLine + " · \(verifyWord) · unverified until evidence is cross-checked against artifacts"
                text += (rosterAscii ? CharacterPanelRenderer.asciiify(line) : line) + "\n"
            } else {
                text += (rosterAscii ? CharacterPanelRenderer.asciiify(computedLine) : computedLine) + "\n"
            }
        }

        // Party DPS additive section (quest q-9-7): combined generation tok/s of
        // the live seats, rendered after the roster.
        let partyDpsReport = try? await Self.partyDpsStatusReport()
        if partyDpsReport == nil {
            FileHandle.standardError.write(Data("tob agent status: party DPS unavailable (oMLX or hc unreachable) — rendering panels only\n".utf8))
        }
        guard let partyDpsReport else { return text }
        return text + renderPartyDps(partyDpsReport)
    }

    /// Party DPS additive section (quest q-9-7): combine the live seats' generation
    /// tok/s with the oMLX usage sampler into one party report.
    static func partyDpsStatusReport() async throws -> PartyStatusReport {
        let kit = TobKit()
        var modelDps: [String: TobModelDps] = [:]
        do {
            let omlxClient = OmlxClient(baseURL: OmlxClient.baseURL(from: nil), apiKey: OmlxClient.resolveAPIKey())
            let usage = try await omlxClient.fetchUsage(range: "today")
            for model in usage.models ?? [] { modelDps[model.modelId ?? ""] = TobModelDps(from: model) }
        } catch {
            // oMLX is optional here: hc-parsed seats still render the party DPS
            // when the sampler backend is down.
        }
        let sampler = AgentSampler(client: HcClient(executable: kit.hcBinary))
        let samples = try await sampler.liveSamples()
        // The unknown-tok/s fallback (idle seats must not inherit the model's
        // daily average) lives in TobKit: partyDps -> fillUnknownTps applies it
        // only to seats whose tokPerSecond is nil and whose status is "working".
        return PartyStatusReport(dps: partyDps(seats: samples, models: modelDps))
    }

    /// Whether the locale in `env` renders UTF-8: the first set of `LC_ALL`,
    /// `LC_CTYPE`, `LANG` decides, case-insensitive (an unset, `C` or `POSIX`
    /// locale means not UTF-8, and the render degrades to plain ASCII).
    static func localeIsUTF8(_ env: [String: String]) -> Bool {
        for key in ["LC_ALL", "LC_CTYPE", "LANG"] {
            guard let value = env[key], !value.isEmpty else { continue }
            let lower = value.lowercased()
            if lower == "c" || lower == "posix" { return false }
            return lower.contains("utf-8") || lower.contains("utf8")
        }
        return false
    }

    /// The character id a scorecard file belongs to: the filename stem minus a
    /// trailing `-scores` (e.g. `flint-scores.jsonl` → `flint`).
    static func characterId(forScorecardPath path: String) -> String {
        let name = URL(fileURLWithPath: path).lastPathComponent
        let stem = (name as NSString).deletingPathExtension
        if stem.hasSuffix("-scores") { return String(stem.dropLast(7)) }
        if stem.hasSuffix("-scorecard") { return String(stem.dropLast(10)) }
        if stem.hasSuffix("-jsonl") { return String(stem.dropLast(6)) }
        return stem
    }

    /// The character roster for this invocation (party-cast-1, amended by
    /// agent-safety-1 scope 2): the one seats config roster
    /// (`~/.config/tob/tob.toml`, `TOB_SEATS` override), mapped onto
    /// characters. A missing or empty seats config yields an honest empty
    /// roster — never a built-in example roster.
    static func characterRoster(env: [String: String]) throws -> [Character] {
        let home = SeatsConfig.configHome(in: env)
        let seats = try SeatsConfig.seats(inHome: home, env: env["TOB_SEATS"])
        return seats.map { SeatsConfig.character(for: $0) }.sorted { $0.id < $1.id }
    }

    /// The party line for one character from the quest store (read-only): a
    /// party is a quest with 2+ distinct assigned workers, and the character
    /// joins when its mapped seat is among them.
    static func party(for character: Character, roster: [Character], questRoot: URL) -> CharacterPartyLine {
        guard let seat = character.seat, seat != "none" else { return CharacterPartyLine(questId: nil, memberIds: []) }
        let quests: [Quest]
        do { quests = try Quest.listQuests(root: questRoot) } catch { return CharacterPartyLine(questId: nil, memberIds: []) }
        for quest in quests.sorted(by: { $0.id < $1.id }) {
            let subs = (try? Quest.subs(of: quest.id, root: questRoot)) ?? []
            // A subquest worker is any configured seat (the roster is config-only);
            // a party is a quest with 2+ distinct assigned workers the character
            // belongs to.
            let workers = Set((subs.map { $0.worker }).filter { !$0.isEmpty })
            guard workers.count >= 2, workers.contains(seat) else { continue }
            let members = roster.filter { !($0.seat ?? "").isEmpty && workers.contains($0.seat ?? "") }
            return CharacterPartyLine(questId: quest.id, memberIds: members.map { $0.id })
        }
        return CharacterPartyLine(questId: nil, memberIds: [])
    }

    /// The log line for one character from its rows. T4 (real characters):
    /// an advisor with no scorecard rows shows its latest ledger event's claim
    /// (e.g. a review_verdict row the council wrote for a delivered verdict)
    /// instead of "no recorded activity" — the panel reads real records.
    static func log(for rows: [ScorecardRow], ledgerEvents: [EvidenceLedgerEvent] = [], actor: String? = nil) -> String {
        if let last = rows.last { return last.task ?? "no recorded activity" }
        if let actor, let latest = ledgerEvents.last(where: { $0.actor == actor }) {
            let claim = latest.claim.trimmingCharacters(in: .whitespacesAndNewlines)
            if !claim.isEmpty {
                let firstLine = claim.components(separatedBy: .newlines).first ?? claim
                return firstLine.count > 80 ? String(firstLine.prefix(77)) + "…" : firstLine
            }
        }
        return "no recorded activity"
    }
}

/// One scorecard file mapped to the character it belongs to.
struct CharacterScorecardGroup: Equatable {
    let characterId: String
    let scorecardPath: String
    let rows: [ScorecardRow]
}

// MARK: - party

/**
 Parties: cast a party — bind roles to configured seats and write the pinned
 party file (`~/.local/share/tob/parties/<name>.toml`).
 */
struct Party: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "party",
        abstract: "Parties: cast a party and write the pinned party file.",
        subcommands: [PartyCast.self]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

struct PartyCast: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "cast", abstract: "Cast a party: bind roles to configured seats and write the pinned party file.")

    @Argument(help: "Party name.")
    var party: String

    @Option(name: .long, help: "Shape: solo, three.")
    var shape: String?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        let file = try PartyCasting.cast(name: party, shape: shape ?? "three", seats: seats)
        let store = PartyFileStore(root: PartyFileStore.partyStoreRoot(env: env["TOB_PARTIES"]))
        try store.save(file)
        print("wrote \(store.rootURL.appendingPathComponent("\(file.name).toml", isDirectory: false).path) (pinned; \(file.seats.count) seats)")
    }
}

// MARK: - agent driving (party-cast-1 build step 4; agent-safety-1 scope 4)

/**
 `tob agent <name> …` driving surface: one seated agent at a time, driven
 through the conductor-facing `Harness` trait (design docs/DESIGN-party-layer.md
 §9.2; the harness trait doc §2; party-cast-1 build step 2's cross-process outcome
 persistence).

 - `send`: spawn-if-needed → consume the launch handle → send → wait; the turn
   handle lands in the session store, so retrying a wait never resends.
 - `stop`: idempotent kill through the trait.
 - `do quest <id>`: resolve the quest's open subquest worker onto a seat, then
   run the quest goal through the same spawn-if-needed → consume-launch → send
   path.
 */
struct AgentSend: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "send", abstract: "Send one turn to a seated agent through the harness trait (spawn-if-needed -> consume the launch handle -> send).")

    @ParentCommand var parent: Agent

    @Argument(help: "The text of the turn.")
    var text: String

    @Option(name: .long, help: "Seconds to wait for the turn to settle. Default 600.")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
        let wait = AgentCommandHarness.waitSeconds(timeout)
        // The backend comes from the seat's `harness` field — an explicit
        // `rune`/`rune-shell` binding, or the Herdr install with the rune default
        // when Herdr is absent (REQ-core-42) — and the driven turn runs through it:
        // spawn-if-needed → consume-the-launch → send → wait.
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        let launchTask = "launched by tob agent send for seat \(seat.name)"
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let driven: (sessionID: String, outcome: Outcome)
        do {
            if backend == "rune" {
                let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
                let runtime = try AgentCommandHarness.runtimeArgv(for: seat, environment: ProcessInfo.processInfo.environment)
                let drivenRune: (sessionID: String, outcome: Outcome)
                do {
                    drivenRune = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: text, timeout: wait, cwd: cwd, runtime: runtime)
                } catch let error as AgentDrivingError {
                    // ONE FIX (ci-freeze-diagnostic): after the drive errors, reap
                    // the spawned session through the same process-local backend;
                    // best effort, an error here is honest and never masks the
                    // drive's error.
                    do {
                        if let live = try AgentCommandHarness.liveSession(for: seat, harness: harness) {
                            try AgentCommandHarness.kill(harness: harness, session: live)
                        }
                    } catch {
                        // The reap's own failure is honest and never masks the
                        // drive's error.
                    }
                    FileHandle.standardError.write(Data("agent send: \(error)\n".utf8))
                    throw ExitCode(1)
                }
                driven = drivenRune
                // ONE FIX (ci-freeze-diagnostic): after the drive completes — done
                // or error — the owning process tears down the spawned session it
                // owns (the rune backend is process-local; the owning process tears
                // its rune sessions down before it exits), so no rune session
                // outlives the drive. Best effort: an error here is honest and
                // never masks the drive's outcome. The herdr leg keeps today (the
                // herdr terminals persist and the suite's stop step owns them).
                do {
                    try AgentCommandHarness.reapDrivenSession(harness: harness, session: drivenRune.sessionID)
                } catch {
                    // ONE FIX (ci-freeze-diagnostic): the reap's own failure is
                    // honest and never masks the drive's outcome, but it is now
                    // said once on stderr so the surviving teardown is visible.
                    FileHandle.standardError.write(Data("agent send: teardown reap failed: \(error)\n".utf8))
                }
            } else {
                let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
                driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: text, timeout: wait, cwd: cwd)
            }
        } catch let error as AgentDrivingError {
            FileHandle.standardError.write(Data("agent send: \(error)\n".utf8))
            throw ExitCode(1)
        }
        AgentSend.report(driven.sessionID, outcome: driven.outcome)
        if let code = AgentSend.exitCode(for: driven.outcome) { throw code }
    }

    /// The conductor-facing consequence of one settled turn, as the process exit
    /// code for the driving command (design: done → 0, blocked → the human gate).
    static func exitCode(for outcome: Outcome) -> ExitCode? {
        switch outcome {
        case .done: return nil
        case .blocked: return ExitCode(9)
        case .error: return ExitCode(1)
        case .message: return nil
        case .noTurn: return nil
        case .unobserved: return ExitCode(2)
        }
    }

    static func report(_ session: String, outcome: Outcome) {
        switch outcome {
        case .done:
            print("\(session) done")
        case .blocked:
            print("\(session) blocked")
        case .error(let reason):
            print("agent send: \(session) error: \(reason)")
        case .message(let message):
            print("\(session) message: \(message)")
        case .noTurn:
            print("\(session) no turn")
        case .unobserved:
            print("\(session) unobserved")
        }
    }
}

struct AgentStop: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "stop", abstract: "Stop a seated agent through the harness trait (idempotent kill).")

    @ParentCommand var parent: Agent

    mutating func run() async throws {
        let kit = TobKit()
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        // Scoped to THIS seat's sessions only: match the tob-owned spawn-time
        // terminal name. Other seats' live sessions are never touched, and a
        // seat name that looks like an address cannot kill that address
        // (agent-safety-1 B1; corvid-agent #58 finding 2).
        if backend == "rune" {
            let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
            let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat)
            if live.isEmpty {
                print("\(parent.seatName ?? "") no live session")
                return
            }
            for session in live { try AgentCommandHarness.kill(harness: harness, session: session.address) }
            print("stopped \(parent.seatName ?? ""): \(live.map { $0.address })")
        } else {
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
            let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat)
            if live.isEmpty {
                print("\(parent.seatName ?? "") no live session")
                return
            }
            for session in live { try AgentCommandHarness.kill(harness: harness, session: session.address) }
            print("stopped \(parent.seatName ?? ""): \(live.map { $0.address })")
        }
    }
}

struct AgentDo: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "do", abstract: "Drive an agent to do a quest through the harness trait.", subcommands: [AgentDoQuest.self])

    mutating func run() async throws {}
}

struct AgentDoQuest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "quest", abstract: "Do one quest through the harness trait (spawn-if-needed -> consume the launch handle -> send the quest goal).")

    @ParentCommand var parent: Agent

    @Argument(help: "The quest id.")
    var quest: String

    @Option(name: .long, help: "Seconds to wait for the turn to settle. Default 600.")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let questsRoot = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let quests = try Quest.listQuests(root: questsRoot)
        guard let found = quests.first(where: { $0.id == quest }) else {
            FileHandle.standardError.write(Data("agent do quest: no quest \(quest) at \(questsRoot.path) — list them with: tob quest list\n".utf8))
            throw ExitCode(1)
        }
        let subs = (try? Quest.subs(of: found.id, root: questsRoot)) ?? []
        let worker = subs.first?.worker
        guard let worker, !worker.isEmpty else {
            FileHandle.standardError.write(Data("agent do quest: no worker assigned to a subquest of \(found.id) — a subquest worker is any configured seat, assign one in the quest records\n".utf8))
            throw ExitCode(1)
        }
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? worker)
        let wait = AgentCommandHarness.waitSeconds(timeout)
        let goal = "quest \(found.id): \(found.goal)"
        // The backend comes from the seat's `harness` field — an explicit
        // `rune`/`rune-shell` binding, or the Herdr install with the rune default
        // when Herdr is absent (REQ-core-42) — and the driven turn runs through it.
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        let launchTask = "launched by tob agent do quest \(found.id) for seat \(seat.name)"
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let driven: (sessionID: String, outcome: Outcome)
        do {
            if backend == "rune" {
                let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
                let runtime = try AgentCommandHarness.runtimeArgv(for: seat, environment: ProcessInfo.processInfo.environment)
                let drivenRune: (sessionID: String, outcome: Outcome)
                do {
                    drivenRune = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: goal, timeout: wait, cwd: cwd, runtime: runtime)
                } catch let error as AgentDrivingError {
                    // ONE FIX (ci-freeze-diagnostic): after the drive errors, reap
                    // the spawned session through the same process-local backend;
                    // best effort, an error here is honest and never masks the
                    // drive's error.
                    do {
                        if let live = try AgentCommandHarness.liveSession(for: seat, harness: harness) {
                            try AgentCommandHarness.kill(harness: harness, session: live)
                        }
                    } catch {
                        // The reap's own failure is honest and never masks the
                        // drive's error.
                    }
                    FileHandle.standardError.write(Data("agent do quest: \(error)\n".utf8))
                    throw ExitCode(1)
                }
                driven = drivenRune
                // ONE FIX (ci-freeze-diagnostic): after the drive completes — done
                // or error — the owning process tears down the spawned session it
                // owns (the rune backend is process-local; the owning process tears
                // its rune sessions down before it exits), so no rune session
                // outlives the drive. Best effort: an error here is honest and
                // never masks the drive's outcome. The herdr leg keeps today (the
                // herdr terminals persist and the suite's stop step owns them).
                do {
                    try AgentCommandHarness.reapDrivenSession(harness: harness, session: drivenRune.sessionID)
                } catch {
                    // ONE FIX (ci-freeze-diagnostic): the reap's own failure is
                    // honest and never masks the drive's outcome, but it is now
                    // said once on stderr so the surviving teardown is visible.
                    FileHandle.standardError.write(Data("agent do quest: teardown reap failed: \(error)\n".utf8))
                }
            } else {
                let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
                driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: goal, timeout: wait, cwd: cwd)
            }
        } catch let error as AgentDrivingError {
            FileHandle.standardError.write(Data("agent do quest: \(error)\n".utf8))
            throw ExitCode(1)
        }
        let sessionID = driven.sessionID
        let outcome = driven.outcome
        AgentSend.report(sessionID, outcome: outcome)
        if let code = AgentSend.exitCode(for: outcome) { throw code }
        // SOURCE 1 (xp-sources-1): a real settled done — the settle site — records
        // the completion row for the seat that drove the quest (the quest id as the
        // work item), under the ledger's flock, kind completion, fixed award (40), the
        // witness tob/<version>. Only a real settle can reach here as a done; blocked,
        // error, unobserved and timeouts never record, so only real settles pay (the
        // one-award-per-(beneficiary, kind, work item) dedup keeps it at one award).
        if outcome == .done {
            let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
            try QuestAwardRecorder.recordCompletion(
                ledger: ledger,
                seat: seat.name,
                questId: found.id,
                claim: "quest \(found.id) settled by \(seat.name)",
                evidence: "quest \(found.id)"
            )
        }
    }
}

// MARK: - agent party (council fanout, party-cast-1 build step 5)

/**
 `tob agent party <party> "<message>"` — the party as advisor poll (design
 docs/DESIGN-party-layer.md §9.3; party-cast-1 design: Leif's decision that the
 poll has no quest board, no lead turn and no decision — advisor seats in turn,
 verdict files, collected replies plus a disagreement line, honest outcomes).

 - The party file is read through the party file store; the advisor-role seats
   are resolved from it onto the configured seats.
 - Per advisor, in party order: spawn-if-needed through the harness trait,
   consume the launch handle, one send of the convening message, wait on the
   send handle against the round's ONE shared conductor deadline (default 600s,
   `--deadline` override).
 - A member that has not produced its turn by the deadline — or for which the
   deadline is already spent — is recorded with its honest outcome and skipped,
   never invented a verdict.
 - A settled member's verdict file is written under the sessions root
   (`<sessions>/<seat>/verdict-<ts>.md`, the turn output) and every reply is
   collected and printed; a disagreement line prints when the verdicts differ.
 - The round is written as a quest log entry through the existing quest log
   mechanism; a round that produces no verdict failed and exits non-zero.
 */
struct AgentParty: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "party", abstract: "Convene an advisor poll: fan the message out to advisor seats in turn, collect verdicts.")

    @Argument(help: "The party name, e.g. main-five.")
    var party: String

    @Argument(help: "The convening message (the task the council reviews).")
    var message: String

    @Option(name: .long, help: "Shared conductor round deadline in seconds. Default 600.")
    var deadline: Double?

    @Option(name: .long, help: "Quest to log the round to (the quest records' log operation).")
    var quest: String?

    /// ONE FIX (ci-freeze-diagnostic): the party command's rune-round teardown —
    /// after a council round through the process-local rune backend, tear down
    /// the sessions the round's harness owns, one kill per advisor, best effort:
    /// an error is honest and never masks the round's result, so the round's
    /// caller reaches this from a defer-style cleanup that covers both the
    /// round's return and its throw. The herdr leg keeps today (herdr terminals
    /// persist; the suite's stop step owns them).
    ///
    /// The kill goes through the TobKit conductor-facing generic seam
    /// (`AgentCommandHarness.kill(harness:session:)` over the harness trait) so
    /// the teardown is one backend call per advisor, best effort, honest, and
    /// never masks the round's result.

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let store = PartyFileStore(root: PartyFileStore.partyStoreRoot(env: env["TOB_PARTIES"]))
        let file: PartyFile?
        do {
            file = try store.load(name: party)
        } catch {
            FileHandle.standardError.write(Data("agent party: party file \(party) is unreadable at \(store.rootURL.path)\n".utf8))
            throw ExitCode(1)
        }
        guard let file else {
            FileHandle.standardError.write(Data("agent party: no party file named \(party) at \(store.rootURL.path) (cast one with: tob party cast --party \(party))\n".utf8))
            throw ExitCode(1)
        }

        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        let advisors = CouncilFanout.advisors(in: file, seats: seats)
        guard !advisors.isEmpty else {
            FileHandle.standardError.write(Data("agent party: party \(party) names no advisor seats to convene (the council needs at least one advisor-role seat)\n".utf8))
            throw ExitCode(1)
        }

        // The council harness is resolved the way the agent verbs resolve theirs:
        // the advisors' backend comes from their `harness` bindings (an explicit
        // `rune`/`rune-shell` binding, or the Herdr-absent default — REQ-core-42)
        // and one harness serves the round; a mixed party refuses honestly. The
        // ONE FIX: this command built the Herdr harness unconditionally, so a
        // rune-leg round still convened through herdr — the poll left herdr
        // terminals alive and the suite's stop step failed its all-gone assertion.
        let backend: String
        do {
            backend = try AgentCommandHarness.councilBackendKind(for: advisors, environment: env)
        } catch {
            FileHandle.standardError.write(Data("agent party: \(error)\n".utf8))
            throw ExitCode(1)
        }
        // REQ-core-45: the advisors' council memory store (overridable for tests).
        let memory = CouncilFanout.CouncilMemory(
            root: URL(fileURLWithPath: env["TOB_ADVISOR_MEMORY"] ?? kit.homeDirectory.appendingPathComponent(".local/share/tob/advisors", isDirectory: true).path)
        )
        let roundMemory = memory
        let roundMessage = message
        let roundDeadlineOverride = deadline
        let round: CouncilFanout.CouncilRoundOutcome
        switch backend {
        case "rune":
            // The all-rune party: one RuneHarness serves the round (runCouncil is
            // generic over the Harness trait, so a single backend instance serves
            // the round; the backend resolves the seat's agent runtime from the
            // seat's template).
            let harness = try AgentCommandHarness.makeRuneBackendHarness(for: advisors[0].seat)
            // ONE FIX (ci-freeze-diagnostic): the round's rune sessions belong to
            // this process — the RuneHarness is process-local and rune sessions
            // are in-process to the owning process (no cross-process persistence,
            // so a later tob process cannot see or stop them) — and the owning
            // process tears its rune sessions down before it exits, so after the
            // round the owning process tears the round's sessions down too: the
            // round runs through the owning-process teardown helper, which wraps
            // the round with a defer that kills each advisor's spawn-name session
            // (best effort, honest, never masking the round's result; the defer
            // covers the round's throw path as well).
            round = try await AgentCommandHarness.runRuneCouncilOwningTeardown(harness: harness, advisors: advisors) {
                try await CouncilFanout.runCouncil(
                    harness: harness,
                    advisors: advisors,
                    message: roundMessage,
                    roundDeadline: Date().addingTimeInterval(CouncilFanout.roundDeadlineSeconds(for: roundDeadlineOverride)),
                    verdictsRoot: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory),
                    roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: roundDeadlineOverride),
                    memory: roundMemory
                )
            }
        case "herdr":
            // The all-herdr party keeps today's HerdrHarness.
            let harness = try AgentCommandHarness.makeHerdrHarness(for: advisors[0].seat, kit: kit, environment: env)
            round = try await CouncilFanout.runCouncil(
                harness: harness,
                advisors: advisors,
                message: message,
                roundDeadline: Date().addingTimeInterval(CouncilFanout.roundDeadlineSeconds(for: deadline)),
                verdictsRoot: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory),
                roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: deadline),
                memory: memory
            )
        default:
            throw AgentDrivingError.unimplementedHarness(seat: advisors[0].seat.name, harness: advisors[0].seat.harness)
        }

        let questsRoot = Quest.questsRoot(env: env["TOB_QUESTS"], home: kit.homeDirectory)
        if let quest, !quest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let note = CouncilFanout.roundNote(party: party, message: message, verdicts: round.verdicts, timedOut: round.timedOut)
            let content = try Quest.log(root: questsRoot, questId: quest, note: note)
            print(content.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        print("council \(party): \(round.verdicts.count) verdict(s) from \(advisors.count) advisor(s)")
        for verdict in round.verdicts {
            print("  \(verdict.seat): \(verdict.verdictKey)")
        }
        if let line = CouncilFanout.disagreementLine(for: round.verdicts) {
            print(line)
        }
        if !round.timedOut.isEmpty {
            print("council \(party): timed out (honest outcomes recorded, no verdict invented): \(round.timedOut.joined(separator: ", "))")
        }
        if !round.errors.isEmpty {
            let reasons = zip(round.errors, round.errorReasons).map { "\($0): \($1)" }.joined(separator: "; ")
            print("council \(party): errors (recorded honestly, the round continued): \(reasons)")
        }
        // The ledger write refused for a verdict is never silent: print it the
        // way errors print, so a refused review_verdict row is visible and the
        // exit stays honest.
        if !round.ledgerErrors.isEmpty {
            print("council \(party): ledger errors (verdicts recorded, their review_verdict rows refused): \(round.ledgerErrors.joined(separator: "; "))")
        }
        if round.verdicts.isEmpty {
            // An advisor poll has no decision and no lead turn: a round that
            // produced no verdict failed — nothing was dispatched from it.
            if let quest, !quest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let note = CouncilFanout.roundNote(party: party, message: message, verdicts: round.verdicts, timedOut: round.timedOut)
                let content = try Quest.log(root: questsRoot, questId: quest, note: note)
                print(content.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            FileHandle.standardError.write(Data("agent party: advisor poll \(party): no advisor produced a verdict; the round failed and nothing was dispatched\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct AgentCouncil: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "council",
        abstract: "Convene an advisor poll: fan the message out to advisor seats in turn, collect verdicts.",
        subcommands: [AgentParty.self]
    )
}

/// SOURCE 1 + SOURCE 2 (xp-sources-1): the tob-side award recorder for one quest
/// settle turn — the ledger the tob-only writer appends under, the witness the
/// row attests and the pay the witnessed-turn rule allows.
enum QuestAwardRecorder {
    /// SOURCE 1: the tob-only writer records a SETTLED completion — kind
    /// completion, fixed award (40), witnessed; the settle that called it is the
    /// witnessed turn this row attests.
    static func recordCompletion(ledger: EvidenceLedger, seat: String, questId: String, claim: String, evidence: String) throws {
        _ = try ledger.recordCompletion(actor: seat, workItem: questId, claim: claim, evidence: evidence)
    }

    /// SOURCE 2 (the Leif-confirmed witnessed-turn rule): the bare quest/sub-done
    /// that no witnessed settled turn backs records the 0-XP unwitnessed row — kind
    /// completion, the unwitnessed award value (0), plainly marked unwitnessed.
    static func recordUnwitnessed(ledger: EvidenceLedger, seat: String, questId: String) throws {
        _ = try ledger.recordUnwitnessed(actor: seat, workItem: questId)
    }

    /// Whether the seat's settled turn on the quest was witnessed: a witnessed
    /// completion row for seat + quest is in the ledger (the settle wrote it).
    static func isWitnessed(ledger: EvidenceLedger, seat: String, questId: String) throws -> Bool {
        let events = try ledger.loadEvents()
        return events.contains { $0.actor == seat && $0.kind == "completion" && $0.workItem == questId && $0.witnessed }
    }
}

// MARK: - quest

/// `tob quest` — one goal per quest, with subquests that let one agent reset its context and resume.
struct QuestCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "quest",
        abstract: "Tob quests: one goal per quest, side quests beside it, and subquests that let one agent reset its context and resume.",
        subcommands: [
            QuestNew.self,
            QuestSide.self,
            QuestSub.self,
            QuestList.self,
            QuestHandoff.self,
            QuestLoop.self,
            QuestLog.self,
            QuestDone.self,
            QuestSubDone.self,
            QuestBlock.self,
        ]
    )
}

struct QuestNew: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "new", abstract: "Create a quest with the given goal.")

    @Argument(help: "The quest goal.")
    var goal: String

    mutating func run() throws {
        // An empty goal would create a goal-less quest record; reject it as a
        // plain usage error before anything is written (quest q-6-4).
        guard !goal.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ValidationError("quest new: a goal is required (got an empty goal)")
        }
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quest = try Quest.newQuest(root: root, goal: goal, kind: .quest)
            print(quest.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest new: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest new failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSide: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "side", abstract: "Create a side quest. It does not change any other quest.")

    @Argument(help: "The side-quest goal.")
    var goal: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quest = try Quest.newQuest(root: root, goal: goal, kind: .side)
            print(quest.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest side: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest side failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSub: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "sub", abstract: "Add a subquest to a quest.")

    @Argument(help: "The parent quest id, e.g. q-1.")
    var questId: String

    @Argument(help: "The subquest goal.")
    var goal: String

    @Option(name: .long, help: "Worker for the subquest: qwen | flint | none (default: none).")
    var worker: String = "none"

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let sub = try Quest.addSubquest(root: root, questId: questId, goal: goal, worker: worker)
            print(sub.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest sub: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest sub failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List Tob quests, and each quest's subquests.")

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quests = try Quest.listQuests(root: root)
            if quests.isEmpty {
                print("no quests yet. Start one with: tob quest new \"<goal>\"")
                return
            }
            for quest in quests {
                print("\(quest.id)  \(quest.kind.rawValue)  \(quest.status.rawValue)  \(quest.goal)")
                if quest.status == .blocked, let reason = quest.blockedReason, !reason.isEmpty {
                    print("  blocked: \(reason)")
                }
                let subs = try Quest.subs(of: quest.id, root: root)
                for sub in subs {
                    print("  \(sub.id)  \(sub.status.rawValue)  worker: \(sub.worker)  \(sub.goal)")
                    if sub.status == .blocked, let reason = sub.blockedReason, !reason.isEmpty {
                        print("    blocked: \(reason)")
                    }
                }
            }
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest list: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest list failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestHandoff: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "handoff", abstract: "Print a quest's goal, status, open subquests, and handoff note.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let handoff = try Quest.handoff(root: root, questId: id)
            print("\(handoff.quest.kind.rawValue) \(handoff.quest.id) — \(handoff.quest.goal)")
            print("status: \(handoff.quest.status.rawValue)")
            if handoff.quest.status == .blocked, let reason = handoff.quest.blockedReason, !reason.isEmpty {
                print("blocked: \(reason)")
            }
            print("handoff:")
            print(handoff.handoffNote)
            print("open subquests:")
            for sub in handoff.openSubquests {
                print("  \(sub.id)  \(sub.status.rawValue)  worker: \(sub.worker)  \(sub.goal)")
                if sub.status == .blocked, let reason = sub.blockedReason, !reason.isEmpty {
                    print("    blocked: \(reason)")
                }
            }
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest handoff: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest handoff failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestLoop: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "loop", abstract: "Print the goal and open subquests until the quest is done. Does not start an agent.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    @Option(name: .long, help: "Seconds between ticks. Default 60.")
    var interval: Double = 60

    @Option(name: .long, help: "Stop after this many ticks even if the quest is still open.")
    var maxTicks: Int?

    @Flag(name: .long, help: "Print the quest's loop snapshot as JSON instead of ticking.")
    var json = false

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        // Validate --max-ticks before ANY output path (including --json): an
        // invalid argument is a usage error no matter which branch runs. A
        // value of 0 runs zero ticks (nothing printed, exit 0, the quest is
        // untouched); a negative value is a plain usage error (quest q-6-4,
        // review round 4 item 7).
        if let maxTicks, maxTicks < 0 {
            throw ValidationError("quest loop: --max-ticks must be 0 or more (got \(maxTicks))")
        }
        if let maxTicks, maxTicks == 0 { return }
        if json {
            do {
                let payload = try Quest.loopJSON(root: root, questId: id)
                print(payload)
            } catch let error as QuestError {
                FileHandle.standardError.write(Data("quest loop: \(error)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("quest loop failed: \(error)\n".utf8))
                throw ExitCode(1)
            }
            return
        }
        var ticks = 0
        while true {
            let line: String
            let status: QuestStatus
            do {
                line = try Quest.loopLine(root: root, questId: id)
                status = try Quest.loadQuest(root: root, id: id).status
            } catch let error as QuestError {
                FileHandle.standardError.write(Data("quest loop: \(error)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("quest loop failed: \(error)\n".utf8))
                throw ExitCode(1)
            }
            print(line)
            ticks += 1
            if status == .done { return }
            if let maxTicks, ticks >= maxTicks { return }
            if interval > 0 {
                Thread.sleep(forTimeInterval: interval)
            }
        }
    }
}

struct QuestLog: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "log", abstract: "Append one line to a quest's handoff note.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    @Argument(help: "The note to append.")
    var note: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let content = try Quest.log(root: root, questId: id, note: note)
            print(content.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest log: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest log failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestDone: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "done", abstract: "Mark a quest done.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        do {
            try Quest.setQuestDone(root: root, questId: id)
            // SOURCE 2 (xp-sources-1, witnessed-turn rule): a quest done pays only
            // when tob witnessed the claiming seat's settled turn on it; a bare done
            // records the 0-XP unwitnessed row instead.
            let subs = (try? Quest.subs(of: id, root: root)) ?? []
            for sub in subs where sub.status == .done {
                if try !QuestAwardRecorder.isWitnessed(ledger: ledger, seat: sub.worker, questId: id) {
                    try QuestAwardRecorder.recordUnwitnessed(ledger: ledger, seat: sub.worker, questId: id)
                }
            }
            print("\(id) done")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest done: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest done failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSubDone: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "sub-done", abstract: "Mark one subquest of one quest done.")

    @Argument(help: "The parent quest id, e.g. q-1.")
    var questId: String

    @Argument(help: "The subquest id, e.g. q-1-1.")
    var subId: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        do {
            let sub = try Quest.loadSub(questId: questId, subId: subId, root: root)
            try Quest.subDone(root: root, questId: questId, subId: subId)
            // SOURCE 2 (xp-sources-1, witnessed-turn rule): the sub-done pays only
            // when tob witnessed the claiming seat's settled turn on the quest; a
            // bare sub-done with no witnessed turn records the 0-XP unwitnessed row.
            if try !QuestAwardRecorder.isWitnessed(ledger: ledger, seat: sub.worker, questId: questId) {
                try QuestAwardRecorder.recordUnwitnessed(ledger: ledger, seat: sub.worker, questId: questId)
            }
            print("\(subId) done")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest sub-done: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest sub-done failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestBlock: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "block", abstract: "Mark a quest or subquest blocked with a reason.")

    @Argument(help: "The quest or subquest id, e.g. q-1 (a subquest is q-1-2).")
    var id: String

    @Argument(help: "The reason the quest is blocked.")
    var reason: [String]

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            try Quest.block(root: root, id: id, reason: reason.joined(separator: " "))
            print("\(id) blocked")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest block: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest block failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: - vault

/// `tob vault` — the one agent vault: `agents/` holds the agent notes, `people/` the human ones.
struct VaultCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "vault",
        abstract: "The one agent vault: agents/ holds agent notes, people/ holds human notes.",
        discussion: """
        One vault, opened in Obsidian. Its root is `~/Vault` (override with `TOB_VAULT`).
        `agents/` holds the agent notes (models, projects, playbooks, decisions, lessons,
        inbox, plus AGENTS.md and index.md) and is its own git repo. `people/<name>` holds
        human notes — a symlink to an existing personal vault or a new folder.

        Agents never read `people/`. `tob vault find` searches `agents/` only unless
        `--all` is passed; `--all` is for humans. `tob vault new` writes agent notes only;
        people write in their own vault (Obsidian).
        """,
        subcommands: [
            VaultInit.self,
            VaultAdd.self,
            VaultNew.self,
            VaultFind.self,
            VaultLs.self,
            VaultIndex.self,
            VaultSyncCommand.self,
            VaultPushCommand.self,
            VaultRead.self,
            VaultPath.self,
        ],
        defaultSubcommand: VaultPath.self
    )

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        print(root.path)
    }
}

struct VaultInit: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "init", abstract: "Create the vault root, agents/ folders, people/, and a root README.md.")

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        let created = Vault.createLayout(root: root)
        for url in created.sorted(by: { $0.path < $1.path }) {
            print("created \(url.path)")
        }
        if created.isEmpty {
            print("nothing to create: \(root.path) already holds the vault layout")
        }
    }
}

struct VaultAdd: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "add", abstract: "Add a human note directory under people/.")

    @Argument(parsing: .remaining, help: "Usage: tob vault add <name> [<path>]")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        guard args.count >= 1 else { throw ValidationError("add requires a name: tob vault add <name> [<path>]") }
        let name = args[0]
        let linkPath = args.count > 1 ? args[1] : nil
        do {
            let result = try Vault.addHuman(root: root, name: name, linkPath: linkPath)
            if result.created {
                if let linkedTo = result.linkedTo {
                    print("linked people/\(name) -> \(linkedTo)")
                } else {
                    print("created people/\(name)")
                }
            }
        } catch let error as VaultError {
            let message: String
            switch error {
            case .invalidName(let n): message = "invalid name: \(n) (must match ^[a-z0-9][a-z0-9-]*$)"
            case .alreadyExists(let n): message = "people/\(n) already exists"
            case .missingFolder(let f): message = "no folder: \(f)"
            case .git(let s): message = s
            case .agentNotesOnly(let f): message = "tob vault new writes agent notes only; people write in their own vault (Obsidian)"
            }
            FileHandle.standardError.write(Data("vault add: \(message)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("vault add failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct VaultNew: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "new", abstract: "Create a dated note in an agents/ folder (inbox/ by default). Agent notes only; people write in their own vault (Obsidian).")

    @Argument(help: "Folder, relative to agents/ (agent notes only; people write in their own vault).")
    var folder: String

    @Argument(help: "Note title.")
    var title: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        do {
            let url = try Vault.newNote(root: root, folder: folder, title: title)
            print(url.path)
        } catch let error as VaultError {
            let message: String
            switch error {
            case .invalidName(let n): message = "invalid name: \(n)"
            case .alreadyExists(let n): message = "exists: \(n)"
            case .missingFolder(let f): message = "no folder \(f) in the vault"
            case .git(let s): message = s
            case .agentNotesOnly(let f): message = "tob vault new writes agent notes only; people write in their own vault (Obsidian)"
            }
            FileHandle.standardError.write(Data("vault new: \(message)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("vault new failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct VaultFind: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "find", abstract: "Search the agent vault (agents/ only, unless --all).")

    @Argument(help: "Regex to search for.")
    var regex: String

    @Flag(help: "Also search people/ (human notes; for humans).")
    var all: Bool = false

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolvedRoot(Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory))
        let rgPath = resolveExecutable("rg")
        var foundAny = false
        for path in Vault.searchPaths(root: root, all: all) {
            let isPeople = all && path == Vault.peopleDirectory(root: root)
            let useRipgrep = rgPath != nil
            let executable = useRipgrep ? (rgPath ?? "rg") : "/usr/bin/grep"
            let arguments: [String] = useRipgrep
                ? Vault.findArgs(regex: regex, paths: [path.path], all: isPeople, useRipgrep: true)
                : Vault.findArgs(regex: regex, paths: [path.path], all: isPeople, useRipgrep: false)
            let result = try Shell.run(executable, arguments: arguments)
            if result.exitCode == 1 { continue } // no match for this path, no output
            if result.exitCode != 0 { continue } // missing/broken path: treat as no match and keep going
            foundAny = true
            for line in result.standardOutput.components(separatedBy: "\n") where !line.isEmpty {
                print(Vault.relativeFindLine(line, root: root))
            }
        }
        if !foundAny { throw ExitCode(1) } // no match anywhere: exit 1, no output
    }
}

struct VaultLs: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "ls", abstract: "List the vault contents (agents/ by default).")

    @Argument(parsing: .remaining, help: "Folder to list (default: agents/).")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        let folder = args.first
        do {
            let children = try Vault.listChildren(root: root, folder: folder)
            for child in children { print(child) }
        } catch let error as VaultError {
            let message: String
            switch error {
            case .invalidName(let n): message = "invalid name: \(n)"
            case .alreadyExists(let n): message = "already exists: \(n)"
            case .missingFolder(let f): message = "no such folder: \(f)"
            case .git(let s): message = s
            case .agentNotesOnly(let f): message = "tob vault new writes agent notes only; people write in their own vault (Obsidian)"
            }
            FileHandle.standardError.write(Data("vault ls: \(message)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("vault ls failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct VaultIndex: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "index", abstract: "Rebuild agents/index.md from the agent notes.")

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        let agents = Vault.agentsDirectory(root: root)
        let entries = Vault.indexEntries(agentsDir: agents)
        let content = Vault.indexContent(entries: entries)
        let url = agents.appendingPathComponent("index.md", isDirectory: false)
        try content.write(to: url, atomically: true, encoding: .utf8)
        print("wrote \(url.path)")
    }
}

struct VaultSyncCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "sync", abstract: "Rebuild the index, then git add -A and commit inside agents/. Never pushes.")

    @Argument(parsing: .remaining, help: "Optional commit message (default: Vault notes yyyy-MM-dd HH:mm)")
    var args: [String] = []

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        let agents = Vault.agentsDirectory(root: root)
        guard FileManager.default.fileExists(atPath: agents.path) else {
            throw ValidationError("no agents/ at \(agents.path); run `tob vault init` first")
        }
        let result = try VaultSync.run(agentsDir: agents, message: args.first)
        print(result.output)
    }
}

struct VaultPushCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "push", abstract: "git pull --rebase and push inside agents/ (Leif's call).")

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        let agents = Vault.agentsDirectory(root: root)
        do {
            print(try VaultPush.run(agentsDir: agents))
        } catch {
            FileHandle.standardError.write(Data("vault push failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct VaultRead: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "read", abstract: "Read an agent-vault note by its vault-relative path (e.g. agents/inbox/<note>.md).")

    @Argument(help: "Note path relative to the vault (e.g. agents/inbox/2026-11-22-hello-world.md).")
    var path: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolvedRoot(Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory))
        switch TobKit.readVaultNote(relativePath: path, root: root) {
        case let .contents(contents):
            print(contents)
        case .refused:
            let failure = TobFailure(failed: "note read", subject: path, nextAction: "refused — the path resolves outside the agent vault's agents/ directory (agent notes only)")
            // Failure diagnostics go to stderr; stdout carries the note body
            // (data) only, so agents can parse it (quest q-6-5, follow-up to
            // the tob#40 block: the refused branch moved with the missing one).
            FileHandle.standardError.write(Data("✗ \(failure.message)\n".utf8))
            throw ExitCode(1)
        case .missing:
            let failure = TobFailure(failed: "note read", subject: path, nextAction: "run 'tob vault new <folder> \"<title>\"' to create the note")
            // Failure diagnostics go to stderr; stdout carries the note body
            // (data) only, so agents can parse it (quest q-6-5).
            FileHandle.standardError.write(Data("✗ \(failure.message)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct VaultPath: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "path", abstract: "Print the vault root.")

    mutating func run() throws {
        let kit = TobKit()
        let root = Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: kit.homeDirectory)
        print(root.path)
    }
}

// MARK: - ledger

/**
 * The evidence ledger: tob's append-only, hash-chained record of the
 * award/evidence events behind the character layer (design §6; the ledger
 * first slice of party-cast-1's XP kinds from real records). XP stays
 * display-only (design §4): the ledger feeds the panel's award math, it never
 * feeds dispatch, prompts, ranking or any decision about what a character is
 * asked to do next.
 */
struct Ledger: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ledger",
        abstract: "The evidence ledger: append-only hash-chained award/evidence events.",
        subcommands: [LedgerList.self, LedgerVerify.self, LedgerCISync.self]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

struct LedgerVerify: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "verify", abstract: "Verify the ledger hash chain against the stored head hash.")

    mutating func run() async throws {
        let kit = TobKit()
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        let events = try ledger.verify()
        let head = try ledger.readHead()
        print("ledger ok: seq \(events.count) event(s), head \(head)")
    }
}

struct LedgerList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List the ledger events.")

    @Option(name: .long, help: "Filter by actor.")
    var actor: String?

    @Flag(name: .long, help: "Print one sorted-key JSON object instead of text.")
    var json: Bool = false

    mutating func run() async throws {
        let kit = TobKit()
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        let events = try ledger.loadEvents()
        let filtered = actor.map { actor in events.filter { $0.actor == actor } } ?? events
        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            guard let data = try? encoder.encode(filtered), let text = String(data: data, encoding: .utf8) else { throw ExitCode(1) }
            print(text)
            return
        }
        for event in filtered {
            // SOURCE 2 (xp-sources-1, the witnessed-turn rule): plain words mark
            // whether the actor's turn was witnessed — a settled done records the
            // witnessed row, a bare sub-done the unwitnessed one. SOURCE 5
            // (usage-xp-1): an unwitnessed usage row is the CAPPED row — the day's
            // 20 paid usage rows are spent — and says capped, not unwitnessed.
            let witnessedWord: String
            if event.kind == "usage" && !event.witnessed {
                witnessedWord = "capped"
            } else {
                witnessedWord = event.witnessed ? "witnessed" : "unwitnessed"
            }
            print("seq \(event.seq) kind \(event.kind) actor \(event.actor) claim \(event.claim) evidence \(event.evidence) witness \(event.witness) \(witnessedWord)")
        }
    }
}

struct LedgerCISync: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "ci-sync", abstract: "Read green CI runs through the gh CLI and pay the authoring seat once per delivered work item (honest n/a when gh is unavailable).")

    @Option(name: .long, help: "The repository to read CI runs for (the origin repo when nil).")
    var repo: String?

    @Option(name: .long, help: "How many CI runs to read. Default 20.")
    var limit: Int = 20

    @Option(name: .long, help: "The authoring seat whose delivered work went green (the pay beneficiary).")
    var author: String?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let repo = repo ?? Self.originRepo(env: env) ?? "."
        let greenRuns: [EvidenceLedger.EvidenceGreenRun]
        do {
            greenRuns = try EvidenceLedger.greenRuns(repo: repo, limit: limit, environment: env)
        } catch {
            // SOURCE 4: gh missing / unauthenticated / failing = honest n/a; the
            // source never invents an award.
            print("ci-sync: honest n/a — \(error)")
            return
        }
        let seats = (try? SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])) ?? []
        var authorIsSeat = false
        if let author, !author.isEmpty {
            authorIsSeat = seats.contains { $0.name == author }
            if !authorIsSeat {
                FileHandle.standardError.write(Data("ci-sync: author '\(author)' is not in the seats roster — no ci green-run award\n".utf8))
            }
        }
        let ledger = EvidenceLedger(env: env["TOB_LEDGER"], home: kit.homeDirectory)
        // Cross-run dedup: seed the per-run dedup set from the ledger itself.
        var seen = Set<String>()
        if let events = try? ledger.loadEvents() {
            for event in events {
                seen.insert("\(event.actor)|\(event.kind)|\(event.workItem)")
            }
        }
        var pays: [EvidenceAward] = []
        for run in greenRuns where EvidenceLedger.isGreen(run) {
            guard let author, !author.isEmpty, authorIsSeat else { continue }
            guard let award = EvidenceLedger.ciAward(beneficiary: author, greenRun: run, kind: "completion") else { continue }
            let key = "\(award.beneficiary)|\(award.kind)|\(award.workItem)"
            if !seen.insert(key).inserted { continue }
            // The test gate (REQ-core-39 source 4, tightened): pay the green run
            // only when its delivered work added tests. An unreadable changed-files
            // shape is an honest n/a; a green run whose diff shows no test additions
            // is an honest n/a too — never an invented award.
            let changedFiles: [String]?
            do { changedFiles = try EvidenceLedger.changedFiles(repo: repo, run: run, environment: env) }
            catch { changedFiles = nil }
            guard let files = changedFiles, !files.isEmpty else {
                print("ci-sync: honest n/a — run \(award.evidence) changed files unreadable, no award")
                continue
            }
            guard files.contains(where: { EvidenceLedger.isTestPath($0) }) else {
                print("ci-sync: honest n/a — run \(award.evidence) added no tests, no award")
                continue
            }
            pays.append(award)
        }
        for award in pays {
            do {
                _ = try ledger.append(actor: award.beneficiary, kind: award.kind, claim: "ci green run \(award.evidence)", evidence: award.evidence, workItem: award.workItem)
            } catch {
                FileHandle.standardError.write(Data("ci-sync: ledger append refused the ci award: \(error)\n".utf8))
                throw ExitCode(1)
            }
        }
        print("ci-sync: \(pays.count) green run pay(s) for \(repo)")
    }

    /// The origin repo of the current checkout (`<owner>/<repo>`), for the CI
    /// read; nil outside a git checkout that has an origin remote.
    static func originRepo(env: [String: String] = ProcessInfo.processInfo.environment) -> String? {
        guard let result = try? Shell.run("git", arguments: ["remote", "get-url", "origin"], environment: env) else { return nil }
        guard result.exitCode == 0 else { return nil }
        return parseOriginRepo(result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// `<owner>/<repo>` from a raw `git remote get-url origin` value: https,
    /// SSH (`git@host:owner/repo`) and local-path forms all resolve; anything
    /// without two tail segments is nil (the caller renders honest n/a).
    static func parseOriginRepo(_ url: String) -> String? {
        var value = url
        if value.hasSuffix(".git") { value = String(value.dropLast(4)) }
        // SSH form (git@host:owner/repo) has no slash separator before the
        // owner; https and local-path forms end in owner/repo path segments.
        if let colon = value.firstIndex(of: ":"), value[...colon].contains("@") {
            let after = value[value.index(after: colon)...]
            let segments = after.split(separator: "/").map(String.init)
            if segments.count >= 2 { return "\(segments[0])/\(segments[1])" }
            return nil
        }
        let segments = value.split(separator: "/").map(String.init)
        guard segments.count >= 2 else { return nil }
        return "\(segments[segments.count - 2])/\(segments[segments.count - 1])"
    }
}
