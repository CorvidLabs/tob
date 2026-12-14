import ArgumentParser
import Foundation
import TobKit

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
        // q-21-3 (dogfood 2026-12-14, REQ-vault-7): agents/ must be a git repo
        // so `tob vault sync` works — init leaves one behind. Idempotent: an
        // existing repo is never re-initialized, and the init is not one of the
        // printed created paths.
        let agents = Vault.agentsDirectory(root: root)
        if try Vault.ensureGitRepo(agentsDir: agents) {
            print("initialized git repo \(agents.path)")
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
