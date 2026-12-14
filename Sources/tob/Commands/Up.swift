import ArgumentParser
import Foundation
import TobKit

// MARK: - up

/// `tob up` — the one-command boot for the self-driving Mac (TOB-11, TOB-13;
/// Leif interview Q10 2026-12-10): starts the resident daemon under a launchd
/// keepalive (a blank day cannot recur), installs or refreshes the dashboard
/// LaunchAgent, and prints a one-screen readiness summary. Idempotent: a
/// second run changes nothing (REQ-core-60).
struct UpCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "up",
        abstract: "Boot the self-driving Mac: daemon under a launchd keepalive, dashboard agent, one-screen readiness summary.",
        discussion: """
        Idempotent: running it twice starts nothing twice. Failures exit
        non-zero with a plain message naming what did not start (TOB-6) and
        never print a secret (TOB-4).
        """,
        subcommands: [UpRun.self, UpStatus.self],
        defaultSubcommand: UpRun.self
    )
}

/// LaunchAgent plumbing shared by the daemon keepalive; mirrors the
/// dashboard's installer shape (DashboardDefaults) with a test seam:
/// TOB_LAUNCHAGENTS_DIR overrides the LaunchAgents directory and
/// TOB_LAUNCHCTL_DRY_RUN skips real launchctl calls (tests, and the
/// readiness probe then reports what WOULD run).
enum UpDefaults {
    static let daemonLabel = "dev.0xleif.tob.daemon"
    static let domain = "gui/\(getuid())"

    static var launchAgentsDir: URL {
        if let override = ProcessInfo.processInfo.environment["TOB_LAUNCHAGENTS_DIR"] {
            return URL(fileURLWithPath: (override as NSString).expandingTildeInPath)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    static var plist: URL { launchAgentsDir.appendingPathComponent("\(daemonLabel).plist") }
    static var log: URL {
        let logs = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs", isDirectory: true)
        return logs.appendingPathComponent("tob-daemon.log")
    }

    /// The exit code of a launchctl call; dry-run (TOB_LAUNCHCTL_DRY_RUN,
    /// the test seam) reports success without touching launchd.
    static func launchctlExit(_ args: [String]) -> Int32? {
        if ProcessInfo.processInfo.environment["TOB_LAUNCHCTL_DRY_RUN"] != nil {
            return 0
        }
        do {
            return try Shell.run("/bin/launchctl", arguments: args).exitCode
        } catch {
            return nil
        }
    }

    static func expand(_ path: String) -> URL {
        URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }

    /// The tob binary a LaunchAgent runs: the stable installed binary
    /// (~/.local/bin/tob) when it exists — a debug build in a repo checkout
    /// is not a stable thing for launchd to keep alive (caught live: `tob
    /// up` from .build/debug pinned the agent to the debug binary) — else
    /// this process's own executable when it lives somewhere stable, else
    /// ~/.local/bin/tob anyway.
    static var tobBinary: String {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let local = home.appendingPathComponent(".local/bin/tob")
        if FileManager.default.isExecutableFile(atPath: local.path) { return local.path }
        if let self_ = ProcessInfo.processInfo.arguments.first,
           self_.hasSuffix("/tob"), self_.hasPrefix("/Users/") {
            return self_
        }
        return local.path
    }

    static func daemonRunning() -> Bool {
        // The daemon lock is the truth (single instance, PID-checked):
        // read the lock file's PID and test liveness. A stale/dead holder
        // counts as not running (the next daemon start would reclaim it).
        guard let config = try? DaemonConfig.load() else { return false }
        let dir = config.stateDirectory
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/state/tob").path
        let lockURL = URL(fileURLWithPath: dir).appendingPathComponent("daemon.lock")
        guard let text = try? String(contentsOf: lockURL, encoding: .utf8) else { return false }
        guard let pid = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)), pid > 0 else { return false }
        return kill(pid_t(pid), 0) == 0
    }
}

struct UpRun: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "run", abstract: "Boot everything (the default `tob up`).")

    mutating func run() async throws {
        let failures = try Self.boot()
        let (summary, allFailures) = try UpCommand.readiness(failures: failures)
        print(summary)
        for note in Self.drainBootNotes() { print(note) }
        if !allFailures.isEmpty { throw ExitCode(1) }
    }

    /// The boot itself, separated from ArgumentParser so tests exercise the
    /// real logic without the parse guard (TOB-9). Returns the failures;
    /// empty means everything started.
    static func boot() throws -> [String] {
        bootNotesStore = []
        var failures: [String] = []
        let home = FileManager.default.homeDirectoryForCurrentUser.path

        // 1. Daemon keepalive LaunchAgent.
        let bin = UpDefaults.tobBinary
        // Dry-run launches nothing, so the real-binary guard is meaningless
        // there (CI runner: a non-executable ~/.local/bin/tob made tobBinary
        // resolve to a path the guard then rejected — tests are hermetic or
        // nothing). The plist still records the resolved path.
        let dryRun = ProcessInfo.processInfo.environment["TOB_LAUNCHCTL_DRY_RUN"] != nil
        guard dryRun || FileManager.default.isExecutableFile(atPath: bin) else {
            failures.append("no executable tob at \(bin) — install tob first")
            throw UpError(failures: failures)
        }
        let daemonPlist: [String: Any] = [
            "Label": UpDefaults.daemonLabel,
            "ProgramArguments": [bin, "daemon", "run"],
            "RunAtLoad": true,
            "KeepAlive": true,
            "ProcessType": "Background",
            "StandardOutPath": UpDefaults.log.path,
            "StandardErrorPath": UpDefaults.log.path,
            "EnvironmentVariables": ["PATH": "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin", "HOME": home],
        ]
        do {
            try FileManager.default.createDirectory(at: UpDefaults.launchAgentsDir, withIntermediateDirectories: true)
            let data = try PropertyListSerialization.data(fromPropertyList: daemonPlist, format: .xml, options: 0)
            // Idempotence (PR #113): if the plist on disk already byte-matches
            // the would-be plist and the agent is already installed (launchctl
            // print exits 0), skip the write + bootout + bootstrap — a second
            // `tob up` changes nothing, leaving the plist mtime untouched.
            let byteMatches: Bool
            if let existing = try? Data(contentsOf: UpDefaults.plist) {
                byteMatches = existing == data
            } else {
                byteMatches = false
            }
            if byteMatches,
               UpDefaults.launchctlExit(["print", "\(UpDefaults.domain)/\(UpDefaults.daemonLabel)"]) == 0 {
                bootNotesStore.append("daemon keepalive agent: already installed")
            } else {
                try data.write(to: UpDefaults.plist, options: .atomic)
                _ = UpDefaults.launchctlExit(["bootout", "\(UpDefaults.domain)/\(UpDefaults.daemonLabel)"])
                // Same race as the dashboard agent (caught live: bootstrapping a
                // label whose previous instance is still reaping fails
                // transiently): retry with a short backoff.
                var daemonBootstrapped = false
                for attempt in 0..<3 {
                    if UpDefaults.launchctlExit(["bootstrap", UpDefaults.domain, UpDefaults.plist.path]) == 0 {
                        daemonBootstrapped = true
                        break
                    }
                    if attempt < 2 { Thread.sleep(forTimeInterval: 1) }
                }
                if !daemonBootstrapped {
                    failures.append("launchctl bootstrap failed for the daemon agent (\(UpDefaults.plist.path))")
                }
            }
        } catch {
            failures.append("could not write the daemon LaunchAgent: \(error.localizedDescription)")
        }

        // 2. Dashboard LaunchAgent (same installer the shipped command uses;
        //    run it in-process by reusing its plists — call the shipped
        //    install command so the two agents cannot drift). Dry-run skips
        //    it entirely: the installer has no LaunchAgents seam of its own,
        //    so letting it run in tests would touch the REAL ~/Library/
        //    LaunchAgents and require a real ~/.local/bin/tob (caught on the
        //    CI runner: UpCommandTests failed with "dashboard install failed:
        //    No executable tob" and would have bootstrapped a real agent on
        //    machines that have one).
        if ProcessInfo.processInfo.environment["TOB_LAUNCHCTL_DRY_RUN"] != nil {
            bootNotesStore.append("dashboard install: skipped (dry run)")
        } else {
            // Same idempotence as the daemon agent: a plist that byte-matches
            // plus an installed agent means the second `tob up` changes
            // nothing (live proof: every run re-bootstrapped the dashboard).
            let plistMatches: Bool
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            let dashPlist = URL(fileURLWithPath: home).appendingPathComponent("Library/LaunchAgents/\(DashboardDefaults.label).plist")
            if let existing = try? Data(contentsOf: dashPlist) {
                let bin = DashboardDefaults.expand("~/.local/bin/tob").path
                let plist: [String: Any] = [
                    "Label": DashboardDefaults.label,
                    "ProgramArguments": [bin, "dashboard", "run", "--data-dir", DashboardDefaults.expand(DashboardDefaults.dataDir).path, "--interval", "60"],
                    "RunAtLoad": true,
                    "KeepAlive": true,
                    "ProcessType": "Background",
                    "StandardOutPath": DashboardDefaults.log.path,
                    "StandardErrorPath": DashboardDefaults.log.path,
                    "EnvironmentVariables": ["PATH": "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin", "HOME": home],
                ]
                plistMatches = (try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)) == existing
            } else {
                plistMatches = false
            }
            if plistMatches,
               DashboardDefaults.launchctl(["print", "\(DashboardDefaults.domain)/\(DashboardDefaults.label)"])?.exitCode == 0 {
                bootNotesStore.append("dashboard agent: already installed")
            } else {
                do {
                    try DashboardInstall.install(binary: "~/.local/bin/tob", dataDir: DashboardDefaults.dataDir, interval: 60)
                } catch {
                    failures.append("dashboard install failed: \(error.localizedDescription)")
                }
            }
        }

        return failures
    }

    /// Notes boot collected that are neither failures nor summary lines
    /// (dry-run skips). Read by the run command after boot; reset by boot
    /// itself so repeated boots do not accumulate stale notes.
    static func drainBootNotes() -> [String] {
        defer { bootNotesStore = [] }
        return bootNotesStore
    }
    private nonisolated(unsafe) static var bootNotesStore: [String] = []
}

struct UpStatus: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "status", abstract: "Print the readiness summary without starting anything.")

    mutating func run() throws {
        // The status subcommand probes without booting — no settle poll.
        let (summary, _) = try UpCommand.readiness(failures: [], settleSeconds: 0)
        print(summary)
    }
}

struct UpError: Error, CustomStringConvertible {
    let failures: [String]
    var description: String {
        "tob up: \(failures.count) thing(s) did not start:\n" + failures.map { "  - \($0)" }.joined(separator: "\n")
    }
}

extension UpCommand {
    /// The one-screen readiness summary (REQ-core-60): daemon, dashboard,
    /// live seats, scheduled jobs. Plain lines, secrets never (TOB-4).
    static func readiness(failures: [String], settleSeconds: Int = 6) throws -> (String, [String]) {
        var lines: [String] = []
        // The boot just asked launchd to start the daemon; the spawn takes a
        // moment to acquire the lock (caught live: run 1's summary said "not
        // running" for a daemon that was up two seconds later). Poll briefly
        // before rendering, but only after a boot — the status subcommand
        // settles instantly.
        if settleSeconds > 0, !UpDefaults.daemonRunning() {
            for _ in 0..<settleSeconds {
                Thread.sleep(forTimeInterval: 1)
                if UpDefaults.daemonRunning() { break }
            }
        }
        let daemonUp = UpDefaults.daemonRunning()
        lines.append("daemon: \(daemonUp ? "running" : "not running")")
        let dashUp = UpDefaults.launchctlExit(["print", "\(DashboardDefaults.domain)/\(DashboardDefaults.label)"]) == 0
        let daemonAgentUp = UpDefaults.launchctlExit(["print", "\(UpDefaults.domain)/\(UpDefaults.daemonLabel)"]) == 0
        lines.append("daemon keepalive agent: \(daemonAgentUp ? "installed" : "not installed")")
        lines.append("dashboard agent: \(dashUp ? "installed" : "not installed")")
        if dashUp {
            lines.append("dashboard: \(DashboardDefaults.expand(DashboardDefaults.dataDir).appendingPathComponent("index.html").path)")
        }

        // Seats + scheduled jobs, loaded independently so one missing file
        // cannot blank the other (TOB-6: every gap gets a plain line).
        do {
            let roster = try TeamRoster.load(configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))
            lines.append("seats: \(roster.members.map(\.key).joined(separator: ", "))")
        } catch {
            lines.append("seats: unreadable — \(error.localizedDescription)")
        }
        do {
            let jobs = try DaemonConfig.load().jobs
            if jobs.isEmpty {
                lines.append("scheduled jobs: none configured (add [[daemon.jobs]] to the tob config)")
            } else {
                lines.append("scheduled jobs: " + jobs.map { "\($0.name) (\($0.seat) @ \($0.schedule))" }.joined(separator: ", "))
            }
        } catch {
            // q-21-2 (dogfood 2026-12-14): DaemonError carries a plain
            // description ("daemon config not found: …");
            // localizedDescription's "The operation could not be completed.
            // (… error 0.)" placeholder must never reach a user-facing
            // summary (TOB-6).
            lines.append("scheduled jobs: none readable — \(DaemonCore.plain(error))")
        }

        // Readiness (PR #113): a settle poll that ends with the daemon not
        // running, or the daemon keepalive agent's launchctl print failing,
        // means the Mac is not up — it is a failure, not a soft warning, so
        // run() prints FAILED and exits non-zero.
        var allFailures = failures
        if settleSeconds > 0, !daemonUp {
            allFailures.append("daemon not running after settle")
        }
        if !daemonAgentUp {
            allFailures.append("daemon keepalive agent not installed")
        }
        if !allFailures.isEmpty {
            lines.append("")
            lines.append("FAILED to start:")
            allFailures.forEach { lines.append("  - \($0)") }
        } else {
            lines.append("up. the Mac drives itself from here — you answer the gates.")
        }
        return (lines.joined(separator: "\n"), allFailures)
    }
}
