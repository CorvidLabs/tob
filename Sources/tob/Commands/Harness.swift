import ArgumentParser
import Foundation
import TobKit

// MARK: - hc (retired passthrough)

/**
 The retired raw `hc` passthrough (TOB-15, q-14-3): `tob hc` used to forward
 every argument to the `hc` binary — the unrecorded, uncapped, ungated side
 door. The subcommand is gone from the registered tree (it no longer renders
 in `tob --help`); the native verbs replaced it — `tob agent` (the seat loop
 and the report channel), `tob task` (the one-off command runs) and
 `tob harness run` (the seat launch). An invocation that still names `hc` is
 refused here, before ASP parses, with one plain line pointing at that verb
 family, so agents following older docs get the pointer instead of a raw
 "unknown subcommand" — and never a forward. Nothing here touches `HcClient`
 or the `hc` binary: the binary stays installed for tob's internal consumers
 (HerdrHarness, AgentsLive, PartyDps, Dashboard) and for the surfaces that
 remain on it directly (attach, keys, machine, `file --on`, server, update,
 connect, schema, events, keep, put, label, `exec --on`).
*/
enum HcRetirement {
    /// The one plain refusal line for an invocation that still names `hc`,
    /// or nil when the argv does not start with the retired verb. Pure over
    /// argv so the real entry point is testable (the `interceptUsageClaim`
    /// pattern).
    static func refusal(for arguments: [String]) -> String? {
        guard arguments.first == "hc" else { return nil }
        return "tob hc is retired — tob talks to agents through its own verbs: tob agent (seat read/wait/send/interrupt), tob task (command runs), tob harness run (seat launches); the hc binary stays installed for the surfaces that remain on it"
    }

    /// The entry-point intercept: when the argv names the retired verb, write
    /// the plain refusal to stderr (stdout stays clean) and throw `ExitCode(1)`;
    /// otherwise do nothing. Called from `Tob.main()` before ASP parses, so a
    /// refused invocation also never reaches the XP pay site.
    static func refuseIfNamed(_ arguments: [String]) throws {
        guard let line = refusal(for: arguments) else { return }
        FileHandle.standardError.write(Data((line + "\n").utf8))
        throw ExitCode(1)
    }
}


// MARK: - harness

/** 
 Drive agent harnesses through the conductor-facing `Harness` trait.

 The `herdr` backend shells out to Herdr Core (`hc`) and is the default when
 Herdr Core is installed; `rune` is the fallback backend and an explicit
 choice on the seat (docs/DESIGN-harness-layer.md §3.1, REQ-core-24).
 */
struct Harness: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "harness",
        abstract: "Drive agent harnesses through the conductor-facing harness trait; backends are herdr (default when installed) and rune (fallback and explicit choice).",
        discussion: """
        The conductor-facing trait (`Harness`) has six operations — spawn, send,
        read, wait, ls, kill — with two backends: `herdr`, which shells out to
        Herdr Core (`hc`) and is the default when Herdr Core is installed, and
        `rune`, the fallback backend and an explicit choice on the seat.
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

    @Argument(help: "Seat name, e.g. qwen4.")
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
        let env = ProcessInfo.processInfo.environment
        let resolved: Seat
        do {
            resolved = try SeatConfig.resolve(name: seat, inHome: home, env: env["TOB_SEATS"])
        } catch let error as SeatError {
            FileHandle.standardError.write(Data("harness run: seat \(seat) refused: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("harness run: seat resolution failed: \(error)\n".utf8))
            throw ExitCode(1)
        }

        // The live-agent concurrency cap (control-plane FR-2, REQ-core-62):
        // when [agents] max_live is set and the live count is at or over it,
        // refuse with a plain message naming the cap and the live holders —
        // before claiming the checkout's writer guard. No cap set means the
        // current behavior: never refused on concurrency.
        do {
            let cap = try SeatsConfig.agentsMaxLive(inHome: SeatConfig.homeDirectory, env: env["TOB_SEATS"])
            if let cap {
                let live = AgentsLive.gather(daemonSocket: DaemonCore.runeSocketURL(env: env, config: nil), environment: env)
                // Fail closed (corvid-agent, PR #122): a cap against an
                // UNKNOWN count enforces nothing — a down source would zero
                // the count and every run would slip past the cap.
                guard live.countKnown else {
                    FileHandle.standardError.write(Data("harness run refused: \(AgentsLive.capUnknownRefusal(cap: cap, live: live))\n".utf8))
                    throw ExitCode(1)
                }
                if live.count >= cap {
                    FileHandle.standardError.write(Data("harness run refused: \(AgentsLive.capRefusal(cap: cap, live: live))\n".utf8))
                    throw ExitCode(1)
                }
            }
        } catch let error as SeatsError {
            FileHandle.standardError.write(Data("harness run refused: \(error)\n".utf8))
            throw ExitCode(1)
        }

        let cwdURL = cwd.map { URL(fileURLWithPath: $0) } ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        // One writer per checkout (REQ-core-56): refuse a checkout another
        // live agent already holds — checked from the git directory, not a
        // lock an agent may skip. Degrades honestly when the dir cannot be
        // probed. The record is released when the run ends.
        do {
            try GitWriterGuard.claim(cwd: cwdURL, environment: env)
        } catch let error as GitWriterGuard.GuardError {
            FileHandle.standardError.write(Data("harness run refused: \(error)\n".utf8))
            throw ExitCode(1)
        }
        defer { GitWriterGuard.release(cwd: cwdURL, environment: env) }
        // The launch runs through the shared `tob harness run` launch seam
        // (`AgentCommandHarness.launchThroughHarnessRun`): the seat's `harness`
        // binding decides the backend, the launch is the Harness trait's spawn
        // plus the launch-turn wait, and the outcome is the backend's honest
        // answer. The conductor's party/quest/send legs launch through the same
        // seam — no conductor path shells out to `hc run` directly; the herdr
        // backend's own `hc` stays inside HerdrHarness (REQ-core-52).
        let sessionName = resolved.template ?? resolved.name
        let launched: (sessionID: String, outcome: Outcome)
        switch resolved.harness {
        case "herdr":
            let harness = HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: ProcessInfo.processInfo.environment)
            launched = try AgentCommandHarness.launchThroughHarnessRun(
                harness: harness,
                seat: resolved,
                task: task,
                cwd: cwdURL,
                timeout: timeout,
                sessionName: sessionName
            )
        case "rune", "rune-shell":
            let harness = RuneHarness()
            launched = try AgentCommandHarness.launchThroughHarnessRun(
                harness: harness,
                seat: resolved,
                task: task,
                cwd: cwdURL,
                timeout: timeout,
                sessionName: sessionName
            )
        default:
            FileHandle.standardError.write(Data("harness run: seat \(resolved.name) binds harness \(resolved.harness), which is not implemented yet (herdr, rune)\n".utf8))
            throw ExitCode(1)
        }
        let sessionID = launched.sessionID
        switch launched.outcome {
        case .done:
            print("\(sessionID) done")
        case .blocked:
            // The honest blocked outcome (t1r9 live finding): name the seat,
            // the session id and the cwd to trust — the seat is never left
            // silently blocked with the task undelivered. Exit 9 (REQ-core-54:
            // the trust dialog is a human/security boundary, never
            // auto-answered by tob code; the caller pre-trusts or
            // re-dispatches).
            print("\(sessionID) blocked — seat \(resolved.name) is waiting on pi's Trust-project-folder dialog; trust the cwd \(cwdURL.path) (or re-dispatch). The task delivers as the first user turn once the dialog is answered.")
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
            // q-21-1 (dogfood 2026-12-14): honor the TOB_SEATS override the
            // way `seat show` does — list and show resolve the same roster
            // (REQ-core-25).
            seats = try SeatConfig.seats(inHome: home, env: ProcessInfo.processInfo.environment["TOB_SEATS"])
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

    @Argument(help: "Seat name, e.g. qwen4.")
    var name: String

    mutating func run() throws {
        let home = SeatConfig.homeDirectory
        let seat: Seat
        do {
            seat = try SeatConfig.resolve(name: name, inHome: home, env: ProcessInfo.processInfo.environment["TOB_SEATS"])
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
