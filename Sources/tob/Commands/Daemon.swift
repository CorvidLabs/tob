import ArgumentParser
import Foundation
import TobKit

// MARK: - daemon

/// `tob daemon` — the resident process that owns scheduled jobs and drives
/// seats through the harness trait (TOB-11). Jobs are config in the seats
/// file (`[daemon]` + `[[daemon.jobs]]`); the daemon itself knows no domain.
struct DaemonCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "daemon",
        abstract: "Resident daemon: scheduled jobs driving seats through the harness trait.",
        discussion: """
        Runs the configured [[daemon.jobs]] at their daily@HH:MM times by
        spawning each job's seat through the harness trait and waiting for the
        run. One instance at a time (daemon.lock); a daily job whose time
        passed while the daemon was down runs exactly once on the next start.
        Every run appends one line (timestamp, job, seat, outcome) to the
        daemon log — never task text or secrets.
        """,
        subcommands: [DaemonRun.self, DaemonStatus.self],
        defaultSubcommand: DaemonRun.self
    )
}

/// Shared state/log path resolution for the daemon command family.
enum DaemonPaths {
    static func stateDirectory(env: [String: String], config: DaemonConfig?) -> URL {
        if let configured = config?.stateDirectory, !configured.isEmpty {
            return URL(fileURLWithPath: (configured as NSString).expandingTildeInPath, isDirectory: true)
        }
        let home = SeatsConfig.configHome(in: env).deletingLastPathComponent() // ~/.config
        return home.deletingLastPathComponent().appendingPathComponent(".local/state/tob", isDirectory: true)
    }

    static func stateFile(env: [String: String], config: DaemonConfig?) -> URL {
        stateDirectory(env: env, config: config).appendingPathComponent("daemon-state.json", isDirectory: false)
    }

    static func lockFile(env: [String: String], config: DaemonConfig?) -> URL {
        stateDirectory(env: env, config: config).appendingPathComponent("daemon.lock", isDirectory: false)
    }

    static func logFile(env: [String: String], config: DaemonConfig?) -> URL {
        stateDirectory(env: env, config: config).appendingPathComponent("daemon.log", isDirectory: false)
    }
}

struct DaemonRun: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "run",
        abstract: "Run the daemon: resident loop by default, --once for a single due-check."
    )

    @Flag(name: .long, help: "Evaluate due jobs once, then exit instead of looping.")
    var once: Bool = false

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let config: DaemonConfig
        do {
            config = try DaemonConfig.load(env: env)
        } catch let error as DaemonError {
            FileHandle.standardError.write(Data("tob daemon: \(error)\n".utf8))
            throw ExitCode(1)
        }
        // REQ-daemon-2: every job — and every seat it names — is validated
        // before anything is spawned. One plain message per problem, non-zero
        // exit, nothing launched.
        var problems: [String] = []
        for job in config.jobs {
            if let problem = job.validate() {
                problems.append("job \(job.name): \(problem)")
                continue
            }
            do {
                _ = try SeatsConfig.resolve(name: job.seat, inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
            } catch {
                problems.append("job \(job.name): seat '\(job.seat)' does not resolve — \(Self.plain(error))")
            }
        }
        if !problems.isEmpty {
            for problem in problems {
                FileHandle.standardError.write(Data("tob daemon: \(problem)\n".utf8))
            }
            throw ExitCode(1)
        }

        let lockURL = DaemonPaths.lockFile(env: env, config: config)
        let lock: DaemonLock
        do {
            lock = try DaemonLock.acquire(url: lockURL)
        } catch let error as DaemonError {
            FileHandle.standardError.write(Data("tob daemon: \(error)\n".utf8))
            throw ExitCode(1)
        }
        defer { lock.release() }

        let stateURL = DaemonPaths.stateFile(env: env, config: config)
        let logURL = DaemonPaths.logFile(env: env, config: config)
        let runner = DaemonRunner(
            config: config,
            harness: HerdrHarness(client: HcClient(executable: "hc"), environment: env),
            stateURL: stateURL,
            logURL: logURL,
            env: env
        )

        if once {
            let results = try runner.runOnce()
            for result in results {
                print(result.logLine())
            }
            let failed = results.contains { $0.outcome == "error" || $0.outcome == "blocked" }
            if failed { throw ExitCode(1) }
            return
        }

        // Resident loop: tick, run due jobs sequentially, repeat. A job that
        // fails is logged and the loop continues; only config/lock failures
        // exit (the launchd supervisor restarts a dead daemon, and the
        // PID-checked lock is reclaimed because the holder is gone).
        while !Task.isCancelled {
            do {
                let results = try runner.runOnce()
                for result in results {
                    print(result.logLine())
                }
            } catch {
                FileHandle.standardError.write(Data("tob daemon: run failed: \(Self.plain(error))\n".utf8))
            }
            try? await Task.sleep(nanoseconds: UInt64(config.tickSeconds) * 1_000_000_000)
        }
    }

    static func plain(_ error: Error) -> String {
        if let error = error as? DaemonError { return error.description }
        if let error = error as? SeatsError { return error.description }
        return String(describing: error)
    }
}

struct DaemonStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Print the configured jobs and each job's last run result."
    )

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let config: DaemonConfig
        do {
            config = try DaemonConfig.load(env: env)
        } catch let error as DaemonError {
            FileHandle.standardError.write(Data("tob daemon status: \(error)\n".utf8))
            throw ExitCode(1)
        }
        guard !config.jobs.isEmpty else {
            print("no daemon jobs configured (add [[daemon.jobs]] entries to \(DaemonConfig.configFileURL(env: env).path))")
            return
        }
        let state = DaemonState.load(url: DaemonPaths.stateFile(env: env, config: config))
        let formatter = ISO8601DateFormatter()
        func column(_ value: String, _ width: Int) -> String {
            value.count >= width ? value : value + String(repeating: " ", count: width - value.count)
        }
        print(column("JOB", 20) + column("SEAT", 18) + column("SCHEDULE", 14) + column("LAST RUN", 22) + "OUTCOME")
        for job in config.jobs.sorted(by: { $0.name < $1.name }) {
            let last = state.lastRuns[job.name].map { formatter.string(from: $0) } ?? "never"
            let outcome = state.lastOutcomes[job.name]?.outcome ?? "-"
            print(column(job.name, 20) + column(job.seat, 18) + column(job.schedule, 14) + column(last, 22) + outcome)
        }
    }
}