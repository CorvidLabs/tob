import ArgumentParser
import Foundation
import TobKit

// MARK: - task

/**
 The task family (q-14-2, TOB-15, inventory plan step 3): one persistent
 non-seat command run through the conductor-facing `Harness` trait — the
 cargo/python/bun/test-suite/CI runs agents drove through the raw `hc run`
 passthrough. A task is NOT a seat: no template, no runtime, no roster — the
 trait's plain command run, whose launch settles `.noTurn` (the design's
 turn-less shape).

 The family honors the same `[agents] max_live` cap (fail closed, refused
 before the guard is claimed) and the same GitWriterGuard (one writer per
 checkout) that `tob harness run` does, so it is never a cap-shaped hole.

 - `run`: spawn the command session; `--bg` comes back at once, the foreground
   waits for the command's exit and passes its exit code through (124 = the
   wait bound fired and the task is still running — hc's own convention).
 - `read`: the task terminal's screen and history.
 - `wait`: the exit of a command run started elsewhere (`--bg`).
 - `stop`: idempotent kill through the trait.
 - `rm`: remove a finished terminal.

 Backend: the herdr backend when the Herdr install is present, the
 daemon-owned rune backend when the tob daemon is serving (its sessions
 survive the conductor), and an honest refusal when neither answers. The
 daemon backend needs `--name` (daemon sessions are addressed by name) and
 `--bg` (it reports state instead of watching an exit).

 XP (q-14-2 step 4): `task run` and `task stop` pay (`usage:task-run:<hash>`
 keyed off the command, `usage:task-stop:<target>`); the reads, the wait and
 `rm` never pay (TOB-10).
 */
struct TaskCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "task",
        abstract: "Run and manage one-off command tasks (the cargo/test/CI runs) through the harness trait.",
        discussion: """
        A task is a plain command run through the Harness trait — no seat, no
        template. Put tob's flags BEFORE the command (the command runs raw):

          tob task run --bg --name build --cwd /path cargo test
          tob task read build --lines 200
          tob task wait build
          tob task stop build
          tob task rm build

        The family honors [agents] max_live (fail closed) and the
        one-writer-per-checkout guard like `tob harness run`.
        """,
        subcommands: [TaskRun.self, TaskRead.self, TaskWait.self, TaskStop.self, TaskRm.self]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

// MARK: task backend resolution

/// The task family's backend (q-14-2): the herdr backend when the Herdr
/// install is present, the daemon-owned rune backend when the tob daemon is
/// serving, and an honest refusal when neither answers — a task run is a
/// terminal the harness trait owns, and there is no third place to put it.
enum TaskBackendResolution {
    enum Backend {
        case herdr(HerdrHarness)
        case runeDaemon(DaemonRuneProxy)
    }

    static func resolve(kit: TobKit, environment: [String: String]) throws -> Backend {
        if AgentCommandHarness.herdrInstallPresent(in: environment) {
            return .herdr(HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: environment))
        }
        let socket = DaemonCore.runeSocketURL(env: environment, config: try? DaemonConfig.load(env: environment))
        if DaemonRuneTransport.isAvailable(socketURL: socket) {
            return .runeDaemon(DaemonRuneProxy(socketURL: socket))
        }
        throw TaskRefusal.noBackend(socket: socket.path)
    }
}

/// The task family's plain refusals (TOB-6): each names what to do next.
enum TaskRefusal: Error, CustomStringConvertible {
    case noBackend(socket: String)
    case daemonNeedsName
    case daemonNoRm
    case daemonForeground
    case runeWait
    case runeRm

    var description: String {
        switch self {
        case .noBackend(let socket):
            return "no task backend answered — the Herdr install is absent and the tob daemon is not serving \(socket) (install Herdr Core, or start the daemon with: tob daemon run); a task run is a terminal the harness trait owns"
        case .daemonNeedsName:
            return "the daemon backend addresses sessions by name — pass --name <N>"
        case .daemonNoRm:
            return "--rm is a herdr terminal flag; daemon-owned rune sessions are reaped by the daemon"
        case .daemonForeground:
            return "without --bg the herdr backend is needed to wait a command's exit — the daemon backend starts the task and reports its state (tob daemon rune status); pass --bg"
        case .runeWait:
            return "wait needs the herdr backend to watch a command's exit; the daemon-owned rune backend reports state instead (tob daemon rune status) — run the task on the herdr backend to wait it"
        case .runeRm:
            return "rune sessions are reaped by the daemon — stop one with: tob task stop <target>"
        }
    }
}

// MARK: task run

struct TaskRun: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "run", abstract: "Run one command as a task session through the harness trait (tob's flags before the command; the command runs raw).")

    @Flag(name: .long, help: "Start the session detached and come back at once (hc run --bg).")
    var bg: Bool = false

    @Option(name: .long, help: "Session name (1-32 of a-z 0-9 - _, unique among live terminals). The daemon backend requires it.")
    var name: String?

    @Option(name: .long, help: "Working directory for the command (default: the current directory).")
    var cwd: String?

    @Option(name: .long, help: "Seconds to wait for the command's exit in the foreground. Unset: hc's own wait bound applies.")
    var timeout: Double?

    @Flag(name: .long, help: "Remove the terminal right after the command exits (herdr backend only).")
    var rm: Bool = false

    @Argument(parsing: .captureForPassthrough, help: "The command and its arguments, raw (the repo's own passthrough shape — tob's flags are recognized, the command's own flags ride through).")
    var command: [String] = []

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let commandText = command.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !commandText.isEmpty else {
            FileHandle.standardError.write(Data("task run: no command given — usage: tob task run [--bg] [--name N] [--cwd P] [--timeout S] [--rm] <command...>\n".utf8))
            throw ExitCode(1)
        }
        do {
            // The live-agent cap first (the harness run's own order): refuse
            // at the cap, fail closed on an unknown count, BEFORE the writer
            // guard is claimed and before anything spawns.
            try Self.enforceLiveCap(env: env)
            let backend = try TaskBackendResolution.resolve(kit: kit, environment: env)
            // The backend's constraints, before any side effect.
            if case .runeDaemon = backend {
                guard let name, !name.trimmingCharacters(in: .whitespaces).isEmpty else { throw TaskRefusal.daemonNeedsName }
                guard !rm else { throw TaskRefusal.daemonNoRm }
                guard bg else { throw TaskRefusal.daemonForeground }
            }
            let cwdURL = cwd.map { URL(fileURLWithPath: $0) } ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            // One writer per checkout (REQ-core-56), the harness run's own
            // guard: refuse a checkout another live agent already holds. The
            // record is released when the run ends.
            do {
                try GitWriterGuard.claim(cwd: cwdURL, environment: env)
            } catch let error as GitWriterGuard.GuardError {
                FileHandle.standardError.write(Data("task run refused: \(error)\n".utf8))
                throw ExitCode(1)
            }
            defer { GitWriterGuard.release(cwd: cwdURL, environment: env) }
            try await Self.launch(
                backend: backend,
                commandText: commandText,
                cwdURL: cwdURL,
                name: name?.trimmingCharacters(in: .whitespaces),
                bg: bg,
                rm: rm,
                timeout: timeout
            )
        } catch let refusal as TaskRefusal {
            FileHandle.standardError.write(Data("task run refused: \(refusal)\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The `[agents] max_live` cap (control-plane FR-2, REQ-core-62), enforced
    /// exactly like `tob harness run`: fail closed when the live count is
    /// unknown (a down source must not zero the count and let every run slip
    /// past), refuse at the cap naming the live holders.
    static func enforceLiveCap(env: [String: String]) throws {
        let cap: Int?
        do {
            cap = try SeatsConfig.agentsMaxLive(inHome: SeatConfig.homeDirectory, env: env["TOB_SEATS"])
        } catch let error as SeatsError {
            FileHandle.standardError.write(Data("task run refused: \(error)\n".utf8))
            throw ExitCode(1)
        }
        guard let cap else { return }
        let live = AgentsLive.gather(daemonSocket: DaemonCore.runeSocketURL(env: env, config: nil), hcPath: TobKit().hcBinary, environment: env)
        guard live.countKnown else {
            FileHandle.standardError.write(Data("task run refused: \(AgentsLive.capUnknownRefusal(cap: cap, live: live))\n".utf8))
            throw ExitCode(1)
        }
        if live.count >= cap {
            FileHandle.standardError.write(Data("task run refused: \(AgentsLive.capRefusal(cap: cap, live: live))\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The spawn through the trait plus the report/wait leg. The plain command
    /// run carries no template: the launch settles `.noTurn` and the
    /// foreground waits the SESSION (`hc wait`), not a launch turn.
    static func launch(
        backend: TaskBackendResolution.Backend,
        commandText: String,
        cwdURL: URL,
        name: String?,
        bg: Bool,
        rm: Bool,
        timeout: Double?
    ) async throws {
        switch backend {
        case .herdr(let harness):
            let options = HarnessSpawnOptions(background: true, timeout: timeout, sessionTag: name, rm: rm)
            let (sessionID, _) = try await AgentCommandHarness.offCooperativePool {
                try harness.spawn(name: name, task: commandText, cwd: cwdURL, options: options)
            }
            guard !bg else {
                let label = name ?? sessionID
                print("\(label) started (\(sessionID))")
                print("read: tob task read \(label) · wait: tob task wait \(label) · stop: tob task stop \(label)")
                return
            }
            let probe = try await AgentCommandHarness.offCooperativePool {
                try harness.waitIdle(sessionID, timeout: timeout)
            }
            try Self.reportSettled(harness: harness, sessionID: sessionID, label: name ?? sessionID, probe: probe, timeout: timeout)
        case .runeDaemon(let proxy):
            let options = HarnessSpawnOptions(background: true, timeout: timeout, sessionTag: name)
            let (sessionID, _) = try await AgentCommandHarness.offCooperativePool {
                try proxy.spawn(name: name, task: commandText, cwd: cwdURL, options: options)
            }
            print("\(sessionID) started (daemon rune)")
            print("state: tob daemon rune status · stop: tob task stop \(sessionID)")
        }
    }

    /// The foreground settle report: the command's own exit code passes
    /// through (scripting sees the real code, hc exec's own convention), 124
    /// is the honest "still running" (hc's convention — the task is alive to
    /// wait on again), and the command's output rides with the report.
    static func reportSettled(harness: HerdrHarness, sessionID: String, label: String, probe: HarnessSessionWait, timeout: Double?) throws {
        guard probe.ended else {
            let bound = timeout.map { "after \(Int($0))s" } ?? "within hc's wait bound"
            print("task \(label) still running \(bound) — wait again: tob task wait \(label), stop it: tob task stop \(label)")
            throw ExitCode(124)
        }
        if let transcript = try? harness.read(sessionID), !transcript.text.isEmpty {
            AgentRead.printTranscript(transcript.text)
        }
        let code = Self.exitPolicy(exitCode: probe.exitCode, outcome: probe.outcome)
        if code != 0 {
            if let exitCode = probe.exitCode, exitCode > 0 {
                print("task \(label) exited with code \(exitCode)")
            } else {
                print("task \(label): \(Self.settleStory(outcome: probe.outcome))")
            }
        }
        if code != 0 { throw ExitCode(code) }
    }

    /// The settled task's process exit code (pure, so tests pin it): the
    /// command's own code when hc reported one, else the honest outcome
    /// mapping (done/message/noTurn 0, blocked 9 — the human gate — anything
    /// else 1).
    static func exitPolicy(exitCode: Int?, outcome: Outcome) -> Int32 {
        if let exitCode, exitCode > 0, exitCode <= Int(Int32.max) { return Int32(exitCode) }
        switch outcome {
        case .done, .message, .noTurn: return 0
        case .blocked: return 9
        case .error, .unobserved: return 1
        }
    }

    /// The honest one-line story of a settled task wait.
    static func settleStory(outcome: Outcome) -> String {
        switch outcome {
        case .done: return "done"
        case .blocked: return "blocked — a person or a trust dialog is needed (never auto-answered)"
        case .error(let reason): return "error: \(reason)"
        case .message(let text): return "message: \(text)"
        case .noTurn: return "no turn"
        case .unobserved: return "unobserved"
        }
    }
}

// MARK: task read

/// `tob task read <target> [--lines N]` — the task terminal's screen and
/// history (the target is its name or address). Read-only: never pays.
struct TaskRead: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "read", abstract: "Read a task terminal's screen and history (the target is its name or address).")

    @Argument(help: "The task session's name or address.")
    var target: String

    @Option(name: .long, help: "Lines of history above the screen (hc read's own default: screen only).")
    var lines: Int?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let backend = try TaskBackendResolution.resolve(kit: kit, environment: env)
            let transcript: HarnessTranscript
            switch backend {
            case .herdr(let harness):
                transcript = try harness.read(target, lines: lines)
            case .runeDaemon(let proxy):
                transcript = try proxy.read(target)
            }
            AgentRead.printTranscript(transcript.text)
        } catch let refusal as TaskRefusal {
            FileHandle.standardError.write(Data("task read: \(refusal)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: task wait

/// `tob task wait <target> [--timeout S]` — the exit of a command run started
/// elsewhere: the same session-level wait and exit-code policy as the
/// foreground `task run`. Read-only: never pays.
struct TaskWait: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "wait", abstract: "Wait for a task's command to exit (the target is its name or address; the exit code passes through, 124 = still running).")

    @Argument(help: "The task session's name or address.")
    var target: String

    @Option(name: .long, help: "Seconds to wait before the honest timeout. Unset: hc's own wait bound applies.")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let backend = try TaskBackendResolution.resolve(kit: kit, environment: env)
            guard case .herdr(let harness) = backend else {
                throw TaskRefusal.runeWait
            }
            let waitTarget = target
            let waitTimeout = timeout
            let probe = try await AgentCommandHarness.offCooperativePool {
                try harness.waitIdle(waitTarget, timeout: waitTimeout)
            }
            guard probe.ended else {
                let bound = timeout.map { "after \(Int($0))s" } ?? "within hc's wait bound"
                print("task \(target) still running \(bound) — wait again: tob task wait \(target), stop it: tob task stop \(target)")
                throw ExitCode(124)
            }
            let code = TaskRun.exitPolicy(exitCode: probe.exitCode, outcome: probe.outcome)
            if code == 0 {
                print("task \(target) done")
            } else if let exitCode = probe.exitCode, exitCode > 0 {
                print("task \(target) exited with code \(exitCode)")
            } else {
                print("task \(target): \(TaskRun.settleStory(outcome: probe.outcome))")
            }
            if code != 0 { throw ExitCode(code) }
        } catch let refusal as TaskRefusal {
            FileHandle.standardError.write(Data("task wait: \(refusal)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: task stop

/// `tob task stop <target>` — the idempotent kill through the trait. Pays
/// `usage:task-stop:<target>` (it changes state, like `agent stop`).
struct TaskStop: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "stop", abstract: "Stop a task session (idempotent kill through the harness trait).")

    @Argument(help: "The task session's name or address.")
    var target: String

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let backend = try TaskBackendResolution.resolve(kit: kit, environment: env)
            let stopTarget = target
            switch backend {
            case .herdr(let harness):
                try await AgentCommandHarness.offCooperativePool { try harness.kill(stopTarget) }
            case .runeDaemon(let proxy):
                try await AgentCommandHarness.offCooperativePool { try proxy.kill(stopTarget) }
            }
            print("stopped \(target)")
        } catch let refusal as TaskRefusal {
            FileHandle.standardError.write(Data("task stop: \(refusal)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: task rm

/// `tob task rm <target>` — remove a FINISHED task terminal (hc rm); hc
/// refuses a live one and the refusal passes through (stop it first). Herdr
/// only: daemon-owned rune sessions are reaped by the daemon.
struct TaskRm: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "rm", abstract: "Remove a finished task terminal (hc rm); a live terminal is refused — stop it first.")

    @Argument(help: "The task session's name or address.")
    var target: String

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let backend = try TaskBackendResolution.resolve(kit: kit, environment: env)
            guard case .herdr(let harness) = backend else {
                throw TaskRefusal.runeRm
            }
            let rmTarget = target
            try await AgentCommandHarness.offCooperativePool { try harness.remove(rmTarget) }
            print("removed \(target)")
        } catch let refusal as TaskRefusal {
            FileHandle.standardError.write(Data("task rm: \(refusal)\n".utf8))
            throw ExitCode(1)
        }
    }
}