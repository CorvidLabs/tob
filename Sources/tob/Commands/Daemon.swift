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
        run. One instance at a time (daemon.lock, PID-checked with a 24h stale
        window; the resident process refreshes its lock every tick); a daily
        job whose slot passed while the daemon was down runs exactly once on
        the next start. Every run appends one line (timestamp, job, seat,
        schedule, outcome, fixed reason class) to the daemon log — never task
        text, cwd, seat output, or any credential material.
        The resident process reads its config at start; restart it to pick up
        job changes.
        """,
        subcommands: [DaemonRun.self, DaemonStatus.self, DaemonRune.self],
        defaultSubcommand: DaemonRun.self
    )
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
        let problems = DaemonCore.validationProblems(config: config, env: env)
        if !problems.isEmpty {
            for problem in problems {
                FileHandle.standardError.write(Data("tob daemon: \(problem)\n".utf8))
            }
            throw ExitCode(1)
        }

        let stateURL = DaemonCore.stateFileURL(env: env, config: config)
        let logURL = DaemonCore.logFileURL(env: env, config: config)
        let lockURL = DaemonCore.lockFileURL(env: env, config: config)

        if once {
            do {
                let results = try DaemonCore.runDue(
                    config: config,
                    env: env,
                    harness: HerdrHarness(client: HcClient(executable: "hc"), environment: env),
                    stateURL: stateURL,
                    logURL: logURL,
                    lockURL: lockURL
                )
                for result in results {
                    print(result.logLine())
                }
                let failed = results.contains { $0.outcome == "error" || $0.outcome == "blocked" }
                if failed { throw ExitCode(1) }
            } catch let error as DaemonError {
                FileHandle.standardError.write(Data("tob daemon: \(error)\n".utf8))
                throw ExitCode(1)
            }
            return
        }

        // Resident loop: one lock for the life of the process, refreshed every
        // tick so a live holder never looks stale; each tick is the same
        // due-check `--once` runs. A job that fails is logged and the loop
        // continues; only config/lock failures exit. A cancelled or
        // sleep-interrupted tick exits cleanly.
        do {
            let lock = try DaemonLock.acquire(url: lockURL)
            defer { lock.release() }
            // The daemon owns the live rune sessions (REQ-daemon-1, Leif's
            // scope approval): this process holds the RuneHarness — wired with
            // the HarnessSessionStore so the outcome record persists — and the
            // rune PTY children it spawns, and it serves the ask-the-daemon
            // seam on its state directory's socket. A conductor party round
            // launched through the seam has its rune sessions owned by this
            // process: they survive the conductor that requested them, and a
            // later tob command reads or stops them by asking the daemon.
            let runeOwner = DaemonRuneSessions(
                backend: RuneHarness(
                    sessionStore: HarnessSessionStore(
                        root: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory)
                    )
                ),
                socketURL: DaemonCore.runeSocketURL(env: env, config: config)
            )
            do {
                try runeOwner.start()
            } catch {
                FileHandle.standardError.write(Data("tob daemon: the rune-session seam failed to start: \(DaemonCore.plain(error))\n".utf8))
                throw ExitCode(1)
            }
            defer { runeOwner.stop() }
            let runner = DaemonRunner(
                config: config,
                harness: HerdrHarness(client: HcClient(executable: "hc"), environment: env),
                stateURL: stateURL,
                logURL: logURL,
                env: env
            )
            while !Task.isCancelled {
                lock.refresh()
                do {
                    let results = try runner.runOnce()
                    for result in results {
                        print(result.logLine())
                    }
                } catch {
                    FileHandle.standardError.write(Data("tob daemon: run failed: \(DaemonCore.plain(error))\n".utf8))
                }
                do {
                    try await Task.sleep(nanoseconds: UInt64(config.tickSeconds) * 1_000_000_000)
                } catch is CancellationError {
                    break
                }
            }
        } catch let error as DaemonError {
            FileHandle.standardError.write(Data("tob daemon: \(error)\n".utf8))
            throw ExitCode(1)
        }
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
        let stateURL = DaemonCore.stateFileURL(env: env, config: config)
        print(DaemonCore.statusTable(config: config, stateURL: stateURL))
    }
}

// MARK: - daemon rune (the ask-the-daemon read/stop surface)

/// `tob daemon rune …` — read or stop a daemon-owned rune session by asking
/// the tob daemon (REQ-daemon-1): the living session is the daemon's (it holds
/// the RuneHarness and the rune PTY children); the HarnessSessionStore file is
/// the outcome record, not the living session. When the daemon is absent the
/// failure is plain and names it — never a hang.
struct DaemonRune: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "rune",
        abstract: "Read or stop a daemon-owned rune session by asking the tob daemon.",
        subcommands: [DaemonRuneReadCommand.self, DaemonRuneStopCommand.self]
    )

    mutating func run() async throws {}
}

struct DaemonRuneReadCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "read",
        abstract: "Print one daemon-owned rune session's bounded transcript (by asking the daemon)."
    )

    @Argument(help: "The rune session to read (e.g. tob-<seat>).")
    var session: String

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let config = try? DaemonConfig.load(env: env)
        do {
            let read = try DaemonRuneClient.read(session: session, socketURL: DaemonCore.runeSocketURL(env: env, config: config))
            let status = read.status?.rawValue ?? "unknown"
            print("\(read.sessionID) status=\(status) complete=\(read.complete) (\(read.how))")
            if !read.text.isEmpty {
                print(read.text)
            }
        } catch let error as DaemonRuneError {
            FileHandle.standardError.write(Data("tob daemon rune read: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("tob daemon rune read: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct DaemonRuneStopCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "stop",
        abstract: "Stop one daemon-owned rune session by asking the daemon (kill)."
    )

    @Argument(help: "The rune session to stop (e.g. tob-<seat>).")
    var session: String

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let config = try? DaemonConfig.load(env: env)
        do {
            try DaemonRuneClient.stop(session: session, socketURL: DaemonCore.runeSocketURL(env: env, config: config))
            print("stopped \(session) (the daemon reaped its rune child)")
        } catch let error as DaemonRuneError {
            FileHandle.standardError.write(Data("tob daemon rune stop: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("tob daemon rune stop: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}
