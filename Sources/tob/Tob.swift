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
    /// point handed in, dedups against the ledger, applies the configured UTC-day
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
            // The usage award and daily cap come from xp.toml (Leif's XP change,
            // REQ-core-41); a malformed file refuses the XP honestly on stderr —
            // the command itself already ran and must not fail for it.
            let xpConfig = try XpSourcesConfig.load(env: environment)
            let roster = try AgentStatus.characterRoster(env: environment)
            guard roster.contains(where: { $0.id == xpConfig.resolveName(claim) || $0.id == claim }) else {
                FileHandle.standardError.write(Data("usage xp: no character '\(claim)' — xp refused\n".utf8))
                return
            }
            let ledger = EvidenceLedger(env: environment["TOB_LEDGER"], home: kit.homeDirectory)
            // One locked decision (review finding 4): dedup, cap and append
            // under the ledger's flock, so a race cannot double-pay.
            _ = try ledger.recordUsageOnce(actor: claim, workItem: workItem, day: EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now()), dailyCap: xpConfig.tobUse.dailyCap)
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
        // q-14-2 (Leif, 2026-12-16): the session-control verbs that change
        // state pay like agent-stop does; the seat launches through the trait
        // (`tob harness run`) pay as usage:harness-run:<seat> — the pre-existing
        // pay gap the inventory step 4 settled. `task rm` pays like `agent rm`
        // (REVIEW-q142 F3): a removal changes state, it is not an observation
        // read. The observation reads (agent read/wait, task read/wait,
        // agents) are not here: reads never pay (TOB-10). The task-run target
        // is the command prose, keyed by the existing shortHash rule below.
        if let harnessRun = command as? HarnessRun { return Tob.UsageWorkItem(verb: "harness-run", target: harnessRun.seat) }
        if let taskRun = command as? TaskRun { return Tob.UsageWorkItem(verb: "task-run", target: taskRun.command.joined(separator: " ")) }
        if let taskStop = command as? TaskStop { return Tob.UsageWorkItem(verb: "task-stop", target: taskStop.target) }
        if let taskRm = command as? TaskRm { return Tob.UsageWorkItem(verb: "task-rm", target: taskRm.target) }
        if let agentInterrupt = command as? AgentInterrupt { return Tob.UsageWorkItem(verb: "agent-interrupt", target: agentInterrupt.parent.seatName ?? "-") }
        if let agentRm = command as? AgentRm { return Tob.UsageWorkItem(verb: "agent-rm", target: agentRm.parent.seatName ?? "-") }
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
        // The bare root `tob --version` prints the version itself (ASP's exact
        // output) plus the passive daily-release hint on stderr when a newer
        // release exists — silent when fresh, current or offline (TOB-19).
        if wantsVersionFlag(arguments) {
            print(TobKit.version)
            await UpdateHintSurface.emit()
            return
        }
        do {
            try HcRetirement.refuseIfNamed(arguments)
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
        abstract: "Tob's local-first agent/CLI toolkit for macOS and Apple Silicon.",
        discussion: """
        TOB's value-add layer: durable cross-project memory (context), a workspace
        dashboard (status/doctor), local image and voice, and an environment
        snapshot. The raw `hc` passthrough is retired — `tob hc …` refuses plainly; tob agent,
        tob task and tob harness run replace it. chough, specsync, and hi: not forwarded — run them directly.
        TobKit links Scribe and Plugin on macOS.
        """,
        version: TobKit.version,
        subcommands: [
            Env.self,
            Projects.self,
            Status.self,
            Doctor.self,
            VaultCommand.self,
            Log.self,
            Context.self,
            QuestCommand.self,
            Guide.self,
            Image.self,
            Voice.self,
            Harness.self,
            TaskCommand.self,
            AgentsCommand.self,
            SeatCommand.self,
            Providers.self,
            Omlx.self,
            Dashboard.self,
            Agent.self,
            AgentCouncil.self,
            Party.self,
            Ledger.self,
            Onboard.self,
            DaemonCommand.self,
            UpCommand.self,
            UpdateCommand.self,
            MorningLessonsCommand.self
        ]
    )

    /// Whether this invocation is the bare root `tob --version` (after the
    /// usage-claim interception): the one path that prints the version itself
    /// so the passive release hint can ride alongside it on stderr. Every
    /// other invocation — including `--version` after a verb — keeps ASP's
    /// own parse and exit behavior untouched (AC5).
    static func wantsVersionFlag(_ arguments: [String]) -> Bool {
        arguments == ["--version"]
    }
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
        // The orchestra line renders the loaded team roster (team.toml in the
        // tob config directory); a malformed file refuses loudly, never a
        // silent default.
        do {
            print(try kit.orchestraSummary)
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        }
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
        // The passive daily-release hint (TOB-19): stderr, non-blocking, and
        // silent unless a confirmed newer release exists.
        await UpdateHintSurface.emit()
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

    mutating func run() throws {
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
        case "models": try runModelsGuide()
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
        print()
        print("Session-first rule (the chough-first cycle):")
        print("  • Open or resume the session FIRST — `chough init --objective \"…\" --intent-scope <family>` for a fresh repo, `chough session new <slug> --objective \"…\"` otherwise.")
        print("  • Run `hi` captures inside the session: a bare capture is a note an agent must redo; a session capture is a work order any agent can resume.")
        print("  • Bind the captures to the change: `chough checkpoint --criterion <id>`, then `chough next` before the first edit.")
    }

    private func runModelsGuide() throws {
        print("📘 Local model orchestra")
        print()
        // The guide is byte-derived from the loaded roster file: a malformed
        // team.toml refuses with the plain message and exit 1, never a silent
        // default that would name seats the file does not carry.
        let roster: TeamRoster
        do {
            roster = try TeamRoster.load(
                configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        }
        print(TobKit.orchestraSummary(for: roster))
        print()
        print("Launch (tob's own verbs — the raw hc passthrough is retired; hc stays installed for the surfaces that remain on it):")
        for member in roster.members {
            print("  tob harness run <seat> \"<task>\" --cwd <checkout>   # seat template: \(member.template)")
        }
        print()
        print("Pi's subagent package is off. Start agents with tob harness run, tob task and tob agent — or hc directly for the surfaces that stay on it (attach, keys).")
        print("The orchestra is all on oMLX at http://127.0.0.1:8000/v1 (Pi provider `omlx`).")
        if let general = roster.members.first(where: { $0.seat.lowercased().contains("default") }) {
            print("Pi's default chat model is omlx/\(general.modelID). Herdr templates pin their own models.")
        }
        print("No local model remembers Chough. Put the house rules in the prompt.")
        print("Server status: `tob omlx status` (sections: Server, Memory, Models, Usage, Live, SSD cache; flags: `--url`, `--range`, `--json`).")
        print("Details: docs/MODELS.md")
    }
}
