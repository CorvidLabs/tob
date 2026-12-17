import ArgumentParser
import Foundation
import TobKit

// MARK: - agent session observation and control (q-14-2)

/**
 The seat observation and control verbs (q-14-2, TOB-15, inventory plan step
 1): the every-cycle path a conductor drives through raw `hc` today —
 `read`, `wait`, `interrupt`, `rm` — as recorded tob verbs over the seat's
 own backend.

 - `read`: the seat's live terminal, screen and (with `--lines`) history.
 - `wait`: the session-level settle (`hc wait` semantics — "wait until it
   stops working"); an idle terminal answers at once, an unsettled wait is the
   honest 124 (hc's own convention: the session is still there to wait on).
 - `interrupt`: the stop key — the current turn stops, the session keeps
   running (`tob agent <name> stop` remains the blunt teardown).
 - `rm`: the finished terminal(s) of the seat; a live one is refused — stop
   it first, the verb never stops a session to remove it.

 Reads and waits never pay XP (TOB-10); interrupt and rm do (they change
 state, like `agent stop`). The rune backend has no cross-process turn wait
 or interrupt — those refuse plainly and name the daemon surface that answers
 (`tob daemon rune status` / `tob daemon rune stop`).
 */

/// The plain refusals of the observation verbs (TOB-6): each names the seat
/// and the command that answers next.
enum AgentSessionRefusal: Error, CustomStringConvertible {
    case noLiveSession(seat: String)
    case daemonAbsent(seat: String, socket: String)
    case runeVerbUnsupported(seat: String, alternative: String)
    case liveSessionForRm(seat: String, addresses: [String])
    case noSessionForRm(seat: String)

    var description: String {
        switch self {
        case .noLiveSession(let seat):
            return "seat \(seat) has no live session — launch one with: tob harness run \(seat) \"<task>\" (or tob agent \(seat) send \"<task>\", which spawns on demand)"
        case .daemonAbsent(let seat, let socket):
            return "seat \(seat) is rune-bound — its sessions are daemon-owned and the tob daemon is not serving \(socket) (start it with: tob daemon run)"
        case .runeVerbUnsupported(let seat, let alternative):
            return "seat \(seat) is rune-bound — the rune backend does not offer this session control; \(alternative)"
        case .liveSessionForRm(let seat, let addresses):
            return "seat \(seat) still has a live session (\(addresses.joined(separator: ", "))) — stop it first (tob agent \(seat) stop), then remove the finished terminal"
        case .noSessionForRm(let seat):
            return "seat \(seat) has no session (live or finished) to remove"
        }
    }
}

/// `tob agent <name> read [--lines N]` — the seat's live terminal through its
/// backend: herdr reads the terminal (screen, plus `--lines` history above
/// it); a rune seat reads its daemon-owned session. Read-only: never pays.
struct AgentRead: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "read", abstract: "Read the seat's live session (screen and, with --lines, history) through the harness backend.")

    @ParentCommand var parent: Agent

    @Option(name: .long, help: "Lines of history above the screen (hc read's own default: screen only).")
    var lines: Int?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
            let backend = try AgentCommandHarness.backendKind(for: seat, environment: env)
            let text: String
            switch backend {
            case "herdr":
                let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: env)
                guard let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat).first else {
                    throw AgentSessionRefusal.noLiveSession(seat: seat.name)
                }
                text = try harness.read(live.address, lines: lines).text
            case "rune":
                let socket = DaemonCore.runeSocketURL(env: env, config: try? DaemonConfig.load(env: env))
                guard DaemonRuneTransport.isAvailable(socketURL: socket) else {
                    throw AgentSessionRefusal.daemonAbsent(seat: seat.name, socket: socket.path)
                }
                let proxy = DaemonRuneProxy(socketURL: socket)
                let spawnName = AgentCommandHarness.spawnName(for: seat)
                guard let live = try proxy.ls().first(where: { $0.state.lowercased() == "live" && $0.name == spawnName }) else {
                    throw AgentSessionRefusal.noLiveSession(seat: seat.name)
                }
                text = try proxy.read(live.address).text
            default:
                throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
            }
            Self.printTranscript(text)
        } catch let refusal as AgentSessionRefusal {
            FileHandle.standardError.write(Data("agent read: \(refusal)\n".utf8))
            throw ExitCode(1)
        } catch let error as HarnessError where HarnessError.isNotFound(error) {
            // F5 (REVIEW-q142): the addressed terminal vanished between the
            // ls and the read — a plain line, never the raw hc JSON blob.
            FileHandle.standardError.write(Data("agent read: the session terminal is gone (hc not_found) — list what exists: tob agents --all\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The read's stdout shape: the transcript text as it is, one ensuring
    /// newline, and an honest empty-screen line (the terminal may
    /// legitimately carry none — never an invented verdict).
    static func printTranscript(_ text: String) {
        if text.isEmpty {
            print("(no output on the screen)")
            return
        }
        if text.hasSuffix("\n") {
            FileHandle.standardOutput.write(Data(text.utf8))
        } else {
            print(text)
        }
    }
}

/// `tob agent <name> wait [--timeout S]` — the seat's live session settle:
/// `hc wait` semantics ("wait until it stops working"), so the every-cycle
/// check-in never sleep-polls. An idle terminal answers at once (`.done`);
/// a blocked one is the human gate (exit 9); an unsettled wait is the honest
/// 124 with the session named. Read-only: never pays.
struct AgentWait: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "wait", abstract: "Wait for the seat's live session to stop working (hc wait semantics; an idle session answers at once).")

    @ParentCommand var parent: Agent

    @Option(name: .long, help: "Seconds to wait before the honest timeout. Default 600.")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
            let backend = try AgentCommandHarness.backendKind(for: seat, environment: env)
            guard backend == "herdr" else {
                throw AgentSessionRefusal.runeVerbUnsupported(
                    seat: seat.name,
                    alternative: "a rune session's state is `tob daemon rune status` (idle: true/false) — the rune backend has no cross-process turn wait"
                )
            }
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: env)
            guard let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat).first else {
                throw AgentSessionRefusal.noLiveSession(seat: seat.name)
            }
            let wait = AgentCommandHarness.waitSeconds(timeout)
            let probe = try harness.waitIdle(live.address, timeout: wait)
            try Self.settleReport(address: live.address, seatName: seat.name, probe: probe, wait: wait)
        } catch let refusal as AgentSessionRefusal {
            FileHandle.standardError.write(Data("agent wait: \(refusal)\n".utf8))
            throw ExitCode(1)
        } catch let error as HarnessError where HarnessError.isNotFound(error) {
            FileHandle.standardError.write(Data("agent wait: the session terminal is gone (hc not_found) — list what exists: tob agents --all\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The settle report: an unsettled wait is the honest timeout (124 — the
    /// session is still there to wait on again, named with the commands that
    /// answer next); a settled one reports through the shared driving report
    /// and exit mapping (done 0, blocked 9, error 1).
    static func settleReport(address: String, seatName: String, probe: HarnessSessionWait, wait: TimeInterval) throws {
        if probe.ended {
            AgentSend.report(address, outcome: probe.outcome)
            if let code = AgentSend.exitCode(for: probe.outcome) { throw code }
            return
        }
        print("\(address) still working after \(Int(wait))s — wait again with: tob agent \(seatName) wait, or stop the turn with: tob agent \(seatName) interrupt")
        throw ExitCode(124)
    }
}

/// `tob agent <name> interrupt` — stop the seat's live turn: hc presses the
/// stop key and reports what happened; the session keeps running. Pays
/// `usage:agent-interrupt:<seat>` (it changes state, like `agent stop`).
struct AgentInterrupt: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "interrupt", abstract: "Stop the seat's live session's current turn (the stop key; the session keeps running — `tob agent <name> stop` is the blunt teardown).")

    @ParentCommand var parent: Agent

    @Option(name: .long, help: "Seconds to watch for an effect (hc interrupt's own default: 10).")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
            let backend = try AgentCommandHarness.backendKind(for: seat, environment: env)
            guard backend == "herdr" else {
                throw AgentSessionRefusal.runeVerbUnsupported(
                    seat: seat.name,
                    alternative: "stop the session with: tob daemon rune stop <session> (the rune backend has no turn interrupt)"
                )
            }
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: env)
            guard let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat).first else {
                throw AgentSessionRefusal.noLiveSession(seat: seat.name)
            }
            let result = try harness.interrupt(live.address, timeout: timeout)
            print("interrupt \(live.address): \(result.outcome) (\(result.key) pressed)")
            switch result.outcome {
            case "stopped", "exited":
                return
            default:
                FileHandle.standardError.write(Data("agent interrupt: the turn did not stop (\(result.outcome)) — the session may not report status; it was left untouched\n".utf8))
                throw ExitCode(1)
            }
        } catch let refusal as AgentSessionRefusal {
            FileHandle.standardError.write(Data("agent interrupt: \(refusal)\n".utf8))
            throw ExitCode(1)
        } catch let error as HarnessError where HarnessError.isNotFound(error) {
            FileHandle.standardError.write(Data("agent interrupt: the session terminal is gone (hc not_found) — list what exists: tob agents --all\n".utf8))
            throw ExitCode(1)
        }
    }
}

/// `tob agent <name> rm` — remove the seat's FINISHED session terminal(s)
/// (hc rm): the cleanup hygiene after `agent stop`. A live session is
/// REFUSED, never removed — stop it first (`tob agent <name> stop`). Pays
/// `usage:agent-rm:<seat>`.
struct AgentRm: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "rm", abstract: "Remove the seat's finished session terminal(s) (hc rm); a live one is refused — stop it first, never removed.")

    @ParentCommand var parent: Agent

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        do {
            let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
            let backend = try AgentCommandHarness.backendKind(for: seat, environment: env)
            guard backend == "herdr" else {
                throw AgentSessionRefusal.runeVerbUnsupported(
                    seat: seat.name,
                    alternative: "rune sessions are reaped by the daemon — stop one with: tob daemon rune stop <session>"
                )
            }
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: env)
            let spawnName = AgentCommandHarness.spawnName(for: seat)
            let refs = try harness.lsAll().filter { $0.name == spawnName }
            let live = refs.filter { $0.state.lowercased() == "live" }
            if !live.isEmpty {
                throw AgentSessionRefusal.liveSessionForRm(seat: seat.name, addresses: live.map(\.address))
            }
            let removable = refs.filter { $0.state.lowercased() != "live" }
            guard !removable.isEmpty else {
                throw AgentSessionRefusal.noSessionForRm(seat: seat.name)
            }
            for ref in removable {
                try harness.remove(ref.address)
                print("removed \(ref.address)")
            }
        } catch let refusal as AgentSessionRefusal {
            FileHandle.standardError.write(Data("agent rm: \(refusal)\n".utf8))
            throw ExitCode(1)
        } catch let error as HarnessError where HarnessError.isNotFound(error) {
            FileHandle.standardError.write(Data("agent rm: a session terminal vanished before it could be removed (hc not_found) — list what exists: tob agents --all\n".utf8))
            throw ExitCode(1)
        }
    }
}
