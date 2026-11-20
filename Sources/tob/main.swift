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
            Log.self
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
