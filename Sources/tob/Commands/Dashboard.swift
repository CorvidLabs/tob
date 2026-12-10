import ArgumentParser
import Foundation
import TobKit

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
        // The roster is loaded before anything renders: a malformed team.toml
        // refuses the build with a plain message (fail closed), never a page
        // rendered from a roster the file did not carry.
        let roster: TeamRoster
        do {
            roster = try TeamRoster.load(
                configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        }
        let paths = DashboardPaths.defaults(dataDirectory: dataDir)
        let client = OmlxClient(baseURL: OmlxClient.baseURL(from: url), apiKey: OmlxClient.resolveAPIKey())
        var state = (try? JSONDecoder().decode(DashboardState.self, from: Data(contentsOf: paths.stateFile))) ?? DashboardState()
        let snapshot = await DashboardCollector.collect(paths: paths, client: client, state: &state, roster: roster)
        try Data(DashboardRenderer.html(snapshot, roster: roster).utf8).write(to: paths.output, options: .atomic)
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
        try Self.install(binary: binary, dataDir: dataDir, interval: interval)
    }

    /// The install itself, callable without ArgumentParser's parse guard
    /// (tob up reuses it so the two LaunchAgents cannot drift).
    static func install(binary: String, dataDir: String, interval: Int) throws {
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
        // Bootstrapping right after a bootout of a RUNNING agent can fail
        // transiently (the old instance is still reaping — caught live:
        // `tob up` run 2 failed while a direct `dashboard install` one
        // second later succeeded). Retry with a short backoff.
        var bootstrapped = false
        for attempt in 0..<3 {
            if let r = DashboardDefaults.launchctl(["bootstrap", DashboardDefaults.domain, DashboardDefaults.plist.path]), r.exitCode == 0 {
                bootstrapped = true
                break
            }
            if attempt < 2 { Thread.sleep(forTimeInterval: 1) }
        }
        guard bootstrapped else {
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
