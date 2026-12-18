import ArgumentParser
import Foundation
import TobKit

// MARK: - agent

/**
 * Character panels for the local agent team (design §5, quest q-18).
 *
 * `tob agent status` renders the character panel: one line per seated
 * character (name, level, xp bar, party) computed read-only from the scorecard
 * evidence and the quest store. `--panel <name>` renders the full sheet;
 * `--json` prints one sorted-key JSON object for agents; `--ascii` forces the
 * plain-ASCII fallback. Read-only: no ledger, no character state writes.
 */
struct Agent: AsyncParsableCommand {
    /// The agent seat/character name — the documented name-first shape
    /// (`tob agent <name> status | send | stop | do quest`); nil renders the
    /// roster (`tob agent status`).
    @Argument(help: "The agent seat/character name; omit for the roster view (name-first: tob agent <name> status | send | stop | do quest).")
    var seatName: String?

    // F3 (v0.4.0 review HIGH): the roster flags also ride the parent, so the
    // bare-verb roster forms (`tob agent status --json`, `tob agent status
    // --panel <seat>`, `tob agent status --ascii`) parse through the real parser
    // — the optional seat positional takes the leading verb token, and the
    // parent's own options are the flag source the bare-verb form needs.
    @Option(name: .shortAndLong, help: "Character panel to render (any configured seat name).")
    var panel: String?

    static let configuration = CommandConfiguration(
        commandName: "agent",
        abstract: "Seated agent driving (name-first: tob agent <name> status | send | stop | do quest | read | wait | interrupt | rm) and the character panel roster (tob agent status).",
        subcommands: [AgentStatus.self, AgentSend.self, AgentStop.self, AgentDo.self, AgentRead.self, AgentWait.self, AgentInterrupt.self, AgentRm.self]
    )

    /// No subcommand dispatched: the optional seat positional above consumed
    /// the leading token, so a bare (`tob agent`) or verb-led (`tob agent status`)
    /// invocation lands here and renders the roster unless the consumed token
    /// named a configured seat.
    mutating func run() async throws {
        // Verb-first driving forms are refused: the documented shape is
        // name-first (`tob agent <name> status | send | stop | do quest`).
        // "party" is included because the README once documented it and the
        // docs now point at `tob council party`; an unknown verb must never
        // silently render the roster (TOB-6).
        if let seatName, ["party", "council"].contains(seatName) {
            let hint = seatName == "council"
                ? "agent: unknown command 'council' — the advisor poll is `tob council party <party> <message>` (not nested under agent)\n"
                : "agent: unknown command '\(seatName)' — the documented shape is name-first: tob agent <name> status | send | stop | do quest | read | wait | interrupt | rm\n"
            FileHandle.standardError.write(Data(hint.utf8))
            FileHandle.standardError.write(Data("Usage: tob agent <name> status | send | stop | do quest | read | wait | interrupt | rm\n".utf8))
            throw ExitCode(1)
        }
        let roster = try AgentStatus.characterRoster(env: ProcessInfo.processInfo.environment)
        let resolvedSeat = seatName.flatMap { name in roster.first { $0.id == name } }
        if let refusal = Agent.unknownSeatRefusal(seatName: seatName, rosterIDs: roster.map { $0.id }) {
            FileHandle.standardError.write(Data(refusal.utf8))
            FileHandle.standardError.write(Data("Usage: tob agent <name> status | send | stop | do quest | read | wait | interrupt | rm\n".utf8))
            throw ExitCode(1)
        }
        let text = try await AgentStatus.render(
            env: ProcessInfo.processInfo.environment,
            seatName: resolvedSeat?.id,
            panel: panel,
            scorecard: [],
            json: false,
            ascii: false,
            profile: nil
        )
        print(text)
    }

    /// The unknown-seat decision (TOB-6, Grok round-3 minor 2): a consumed
    /// token that is neither a driving verb nor a known seat is a refusal —
    /// a typoed seat must never silently render the roster. Nil when the
    /// roster should render (bare or verb-led forms) or the seat is known.
    static func unknownSeatRefusal(seatName: String?, rosterIDs: [String]) -> String? {
        // q-14-2: the observation verbs (read, wait, interrupt, rm) join the
        // documented driving verbs — a verb-led form renders the roster like
        // the others; a name that is neither verb nor seat still refuses.
        let drivingVerbs = ["status", "send", "stop", "do", "read", "wait", "interrupt", "rm"]
        guard let name = seatName, !drivingVerbs.contains(name), !rosterIDs.contains(name) else {
            return nil
        }
        return "agent: unknown seat '\(name)' — known seats: \(rosterIDs.joined(separator: ", "))\n"
    }
}

struct Party: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "party",
        abstract: "Parties: cast a party, switch its backend, and write the pinned party file.",
        subcommands: [PartyCast.self, PartyHarnessSwitch.self]
    )

    mutating func run() async throws {
        // no-op parent; subcommands drive it
    }
}

/// `tob party harness <party> herdr|rune` — the one command that switches the
/// whole party between the herdr and rune backends and prints which backend is
/// live, by name (party-harness-driving, REQ-core-52). A mixed party refuses
/// plainly, naming the seats and their conflicting bindings.
struct PartyHarnessSwitch: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "harness",
        abstract: "Switch the whole party between the herdr and rune backends; prints which backend is live."
    )

    @Argument(help: "Party name.")
    var party: String

    @Argument(help: "The backend to switch the whole party to: herdr or rune.")
    var backend: String

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let result: PartyHarnessSwitching.SwitchResult
        do {
            result = try PartyHarnessSwitching.switchParty(
                name: party,
                to: backend,
                partiesRoot: PartyFileStore.partyStoreRoot(env: env["TOB_PARTIES"]),
                seatsFile: SeatsConfig.seatsFileURL(env: env["TOB_SEATS"], home: SeatsConfig.configHome(in: env)),
                environment: env
            )
        } catch let error as PartyError {
            FileHandle.standardError.write(Data("party harness: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("party harness: \(error)\n".utf8))
            throw ExitCode(1)
        }
        let seatList = result.seats.joined(separator: ", ")
        if result.switched {
            print("party \(result.party): switched — live backend \(result.backend) (seats: \(seatList))")
        } else {
            print("party \(result.party): live backend \(result.backend) (seats: \(seatList)) — already on \(result.backend)")
        }
    }
}

struct PartyCast: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "cast", abstract: "Cast a party: bind roles to configured seats and write the pinned party file.")

    @Argument(help: "Party name.")
    var party: String

    @Option(name: .long, help: "Shape: solo, three.")
    var shape: String?

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        let file = try PartyCasting.cast(name: party, shape: shape ?? "three", seats: seats)
        let store = PartyFileStore(root: PartyFileStore.partyStoreRoot(env: env["TOB_PARTIES"]))
        try store.save(file)
        print("wrote \(store.rootURL.appendingPathComponent("\(file.name).toml", isDirectory: false).path) (pinned; \(file.seats.count) seats)")
        // F11 (design docs/DESIGN-party-layer.md §7–§8): the named degraded path
        // or the queued review is part of the cast report — never a silent
        // substitution (the warning is also recorded in the pinned file).
        if let reviewWarning = file.reviewWarning, !reviewWarning.isEmpty {
            print(reviewWarning)
        }
    }
}

// MARK: - agent driving (party-cast-1 build step 4; agent-safety-1 scope 4)

/**
 `tob agent <name> …` driving surface: one seated agent at a time, driven
 through the conductor-facing `Harness` trait (design docs/DESIGN-party-layer.md
 §9.2; the harness trait doc §2; party-cast-1 build step 2's cross-process outcome
 persistence).

 - `send`: spawn-if-needed → consume the launch handle → send → wait; the turn
   handle lands in the session store, so retrying a wait never resends.
 - `stop`: idempotent kill through the trait.
 - `do quest <id>`: resolve the quest's open subquest worker onto a seat, then
   run the quest goal through the same spawn-if-needed → consume-launch → send
   path.
 */
struct AgentSend: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "send", abstract: "Send one turn to a seated agent through the harness trait (spawn-if-needed -> consume the launch handle -> send), or to one live address with --address (the report channel: never spawns).")

    @ParentCommand var parent: Agent

    @Argument(help: "The text of the turn.")
    var text: String

    @Option(name: .long, help: "Seconds to wait for the turn to settle. Default 600.")
    var timeout: Double?

    /// q-14-2 report channel: target one live session address directly (a
    /// conductor whose terminal was launched under another name) instead of
    /// the seat's own spawn-name session — the verb routes to the address and
    /// never runs the spawn-if-needed leg, so no duplicate session appears.
    @Option(name: .long, help: "Send to this live session address directly (the report channel) instead of the seat's own session; never spawns.")
    var address: String?

    mutating func run() async throws {
        let kit = TobKit()
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
        let wait = AgentCommandHarness.waitSeconds(timeout)
        // The backend comes from the seat's `harness` field — an explicit
        // `rune`/`rune-shell` binding, or the Herdr install with the rune default
        // when Herdr is absent (REQ-core-42) — and the driven turn runs through it:
        // spawn-if-needed → consume-the-launch → send → wait.
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        // The report channel (q-14-2): --address targets a live session
        // directly — one send and settle, never the spawn-if-needed leg.
        let addressed = address?.trimmingCharacters(in: .whitespaces) ?? ""
        if !addressed.isEmpty {
            let driven: (sessionID: String, outcome: Outcome)
            do {
                driven = try await AgentSend.toAddress(backend: backend, seat: seat, kit: kit, address: addressed, text: text, timeout: wait)
            } catch let error as AgentDrivingError {
                FileHandle.standardError.write(Data("agent send: \(error)\n".utf8))
                throw ExitCode(1)
            }
            AgentSend.report(driven.sessionID, outcome: driven.outcome)
            if let code = AgentSend.exitCode(for: driven.outcome) { throw code }
            return
        }
        let launchTask = "launched by tob agent send for seat \(seat.name)"
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let driven: (sessionID: String, outcome: Outcome)
        do {
            if backend == "rune" {
                let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
                let runtime = try AgentCommandHarness.runtimeArgv(for: seat, environment: ProcessInfo.processInfo.environment)
                let drivenRune: (sessionID: String, outcome: Outcome)
                do {
                    drivenRune = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: text, timeout: wait, cwd: cwd, runtime: runtime)
                } catch let error as AgentDrivingError {
                    // ONE FIX (ci-freeze-diagnostic): after the drive errors, reap
                    // the spawned session through the same process-local backend;
                    // best effort, an error here is honest and never masks the
                    // drive's error.
                    do {
                        if let live = try AgentCommandHarness.liveSession(for: seat, harness: harness) {
                            try AgentCommandHarness.kill(harness: harness, session: live)
                        }
                    } catch {
                        // The reap's own failure is honest and never masks the
                        // drive's error.
                    }
                    FileHandle.standardError.write(Data("agent send: \(error)\n".utf8))
                    throw ExitCode(1)
                }
                driven = drivenRune
                // ONE FIX (ci-freeze-diagnostic): after the drive completes — done
                // or error — the owning process tears down the spawned session it
                // owns (the rune backend is process-local; the owning process tears
                // its rune sessions down before it exits), so no rune session
                // outlives the drive. Best effort: an error here is honest and
                // never masks the drive's outcome. The herdr leg keeps today (the
                // herdr terminals persist and the suite's stop step owns them).
                do {
                    try AgentCommandHarness.reapDrivenSession(harness: harness, session: drivenRune.sessionID)
                } catch {
                    // ONE FIX (ci-freeze-diagnostic): the reap's own failure is
                    // honest and never masks the drive's outcome, but it is now
                    // said once on stderr so the surviving teardown is visible.
                    FileHandle.standardError.write(Data("agent send: teardown reap failed: \(error)\n".utf8))
                }
            } else {
                let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
                driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: text, timeout: wait, cwd: cwd)
            }
        } catch let error as AgentDrivingError {
            FileHandle.standardError.write(Data("agent send: \(error)\n".utf8))
            throw ExitCode(1)
        }
        AgentSend.report(driven.sessionID, outcome: driven.outcome)
        if let code = AgentSend.exitCode(for: driven.outcome) { throw code }
    }

    /// The conductor-facing consequence of one settled turn, as the process exit
    /// code for the driving command (design: done → 0, blocked → the human gate).
    static func exitCode(for outcome: Outcome) -> ExitCode? {
        switch outcome {
        case .done: return nil
        case .blocked: return ExitCode(9)
        case .error: return ExitCode(1)
        case .message: return nil
        case .noTurn: return nil
        case .unobserved: return ExitCode(2)
        }
    }

    /// The addressed send (q-14-2 report channel): one send + settle against
    /// the named live session through the seat's backend — herdr sends to the
    /// terminal at the address (the backend's own not_found refusal passes
    /// through); a rune seat sends to a daemon-owned session and refuses
    /// plainly when the daemon is not serving (rune sessions are daemon-owned;
    /// there is no process-local address space to send into).
    static func toAddress(backend: String, seat: SeatsSeat, kit: TobKit, address: String, text: String, timeout: TimeInterval) async throws -> (sessionID: String, outcome: Outcome) {
        switch backend {
        case "herdr":
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
            return try await AgentCommandHarness.offCooperativePool {
                let handle = try harness.send(address, text: text)
                let outcome = try harness.wait(handle, timeout: timeout)
                return (address, outcome)
            }
        case "rune":
            let env = ProcessInfo.processInfo.environment
            let socket = DaemonCore.runeSocketURL(env: env, config: try? DaemonConfig.load(env: env))
            guard DaemonRuneTransport.isAvailable(socketURL: socket) else {
                throw AgentDrivingError.addressNeedsDaemon(seat: seat.name, address: address)
            }
            let proxy = DaemonRuneProxy(socketURL: socket)
            return try await AgentCommandHarness.offCooperativePool {
                let handle = try proxy.send(address, text: text)
                let outcome = try proxy.wait(handle, timeout: timeout)
                return (address, outcome)
            }
        default:
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
    }

    static func report(_ session: String, outcome: Outcome) {
        switch outcome {
        case .done:
            print("\(session) done")
        case .blocked:
            print("\(session) blocked")
        case .error(let reason):
            print("agent send: \(session) error: \(reason)")
        case .message(let message):
            print("\(session) message: \(message)")
        case .noTurn:
            print("\(session) no turn")
        case .unobserved:
            print("\(session) unobserved")
        }
    }
}

struct AgentStop: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "stop", abstract: "Stop a seated agent through the harness trait (idempotent kill).")

    @ParentCommand var parent: Agent

    mutating func run() async throws {
        let kit = TobKit()
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? "")
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        // Scoped to THIS seat's sessions only: match the tob-owned spawn-time
        // terminal name. Other seats' live sessions are never touched, and a
        // seat name that looks like an address cannot kill that address
        // (agent-safety-1 B1; corvid-agent #58 finding 2).
        if backend == "rune" {
            let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
            let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat)
            if live.isEmpty {
                print("\(parent.seatName ?? "") no live session")
                return
            }
            for session in live { try AgentCommandHarness.kill(harness: harness, session: session.address) }
            print("stopped \(parent.seatName ?? ""): \(live.map { $0.address })")
        } else {
            let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
            let live = try AgentCommandHarness.liveRefs(harness: harness, seat: seat)
            if live.isEmpty {
                print("\(parent.seatName ?? "") no live session")
                return
            }
            for session in live { try AgentCommandHarness.kill(harness: harness, session: session.address) }
            print("stopped \(parent.seatName ?? ""): \(live.map { $0.address })")
        }
    }
}

struct AgentDo: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "do", abstract: "Drive an agent to do a quest through the harness trait.", subcommands: [AgentDoQuest.self])

    mutating func run() async throws {}
}

struct AgentDoQuest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "quest", abstract: "Do one quest through the harness trait (spawn-if-needed -> consume the launch handle -> send the quest goal).")

    @ParentCommand var parent: Agent

    @Argument(help: "The quest id.")
    var quest: String

    @Option(name: .long, help: "Seconds to wait for the turn to settle. Default 600.")
    var timeout: Double?

    mutating func run() async throws {
        let kit = TobKit()
        let questsRoot = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let quests = try Quest.listQuests(root: questsRoot)
        guard let found = quests.first(where: { $0.id == quest }) else {
            FileHandle.standardError.write(Data("agent do quest: no quest \(quest) at \(questsRoot.path) — list them with: tob quest list\n".utf8))
            throw ExitCode(1)
        }
        let subs = (try? Quest.subs(of: found.id, root: questsRoot)) ?? []
        let worker = subs.first?.worker
        guard let worker, !worker.isEmpty else {
            FileHandle.standardError.write(Data("agent do quest: no worker assigned to a subquest of \(found.id) — a subquest worker is any configured seat, assign one in the quest records\n".utf8))
            throw ExitCode(1)
        }
        let seat = try AgentCommandHarness.seat(forName: parent.seatName ?? worker)
        let wait = AgentCommandHarness.waitSeconds(timeout)
        let goal = "quest \(found.id): \(found.goal)"
        // The backend comes from the seat's `harness` field — an explicit
        // `rune`/`rune-shell` binding, or the Herdr install with the rune default
        // when Herdr is absent (REQ-core-42) — and the driven turn runs through it.
        let backend = try AgentCommandHarness.backendKind(for: seat, environment: ProcessInfo.processInfo.environment)
        let launchTask = "launched by tob agent do quest \(found.id) for seat \(seat.name)"
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let driven: (sessionID: String, outcome: Outcome)
        do {
            if backend == "rune" {
                let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
                let runtime = try AgentCommandHarness.runtimeArgv(for: seat, environment: ProcessInfo.processInfo.environment)
                let drivenRune: (sessionID: String, outcome: Outcome)
                do {
                    drivenRune = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: goal, timeout: wait, cwd: cwd, runtime: runtime)
                } catch let error as AgentDrivingError {
                    // ONE FIX (ci-freeze-diagnostic): after the drive errors, reap
                    // the spawned session through the same process-local backend;
                    // best effort, an error here is honest and never masks the
                    // drive's error.
                    do {
                        if let live = try AgentCommandHarness.liveSession(for: seat, harness: harness) {
                            try AgentCommandHarness.kill(harness: harness, session: live)
                        }
                    } catch {
                        // The reap's own failure is honest and never masks the
                        // drive's error.
                    }
                    FileHandle.standardError.write(Data("agent do quest: \(error)\n".utf8))
                    throw ExitCode(1)
                }
                driven = drivenRune
                // ONE FIX (ci-freeze-diagnostic): after the drive completes — done
                // or error — the owning process tears down the spawned session it
                // owns (the rune backend is process-local; the owning process tears
                // its rune sessions down before it exits), so no rune session
                // outlives the drive. Best effort: an error here is honest and
                // never masks the drive's outcome. The herdr leg keeps today (the
                // herdr terminals persist and the suite's stop step owns them).
                do {
                    try AgentCommandHarness.reapDrivenSession(harness: harness, session: drivenRune.sessionID)
                } catch {
                    // ONE FIX (ci-freeze-diagnostic): the reap's own failure is
                    // honest and never masks the drive's outcome, but it is now
                    // said once on stderr so the surviving teardown is visible.
                    FileHandle.standardError.write(Data("agent do quest: teardown reap failed: \(error)\n".utf8))
                }
            } else {
                let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: ProcessInfo.processInfo.environment)
                driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: launchTask, sendText: goal, timeout: wait, cwd: cwd)
            }
        } catch let error as AgentDrivingError {
            FileHandle.standardError.write(Data("agent do quest: \(error)\n".utf8))
            throw ExitCode(1)
        }
        let sessionID = driven.sessionID
        let outcome = driven.outcome
        AgentSend.report(sessionID, outcome: outcome)
        if let code = AgentSend.exitCode(for: outcome) { throw code }
        // SOURCE 1 (xp-sources-1): a real settled done — the settle site — records
        // the completion row for the seat that drove the quest (the quest id as the
        // work item), under the ledger's flock, kind completion, fixed award (40), the
        // witness tob/<version>. Only a real settle can reach here as a done; blocked,
        // error, unobserved and timeouts never record, so only real settles pay (the
        // one-award-per-(beneficiary, kind, work item) dedup keeps it at one award).
        if outcome == .done {
            let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
            try QuestAwardRecorder.recordCompletion(
                ledger: ledger,
                seat: seat.name,
                questId: found.id,
                claim: "quest \(found.id) settled by \(seat.name)",
                evidence: "quest \(found.id)"
            )
        }
    }
}

// MARK: - agent party (council fanout, party-cast-1 build step 5)

/**
 `tob agent party <party> "<message>"` — the party as advisor poll (design
 docs/DESIGN-party-layer.md §9.3; party-cast-1 design: Leif's decision that the
 poll has no quest board, no lead turn and no decision — advisor seats in turn,
 verdict files, collected replies plus a disagreement line, honest outcomes).

 - The party file is read through the party file store; the advisor-role seats
   are resolved from it onto the configured seats.
 - Per advisor, in party order: spawn-if-needed through the harness trait,
   consume the launch handle, one send of the convening message, wait on the
   send handle against the round's ONE shared conductor deadline (default 600s,
   `--deadline` override).
 - A member that has not produced its turn by the deadline — or for which the
   deadline is already spent — is recorded with its honest outcome and skipped,
   never invented a verdict.
 - A settled member's verdict file is written under the sessions root
   (`<sessions>/<seat>/verdict-<ts>.md`, the turn output) and every reply is
   collected and printed; a disagreement line prints when the verdicts differ.
 - The round is written as a quest log entry through the existing quest log
   mechanism; a round that produces no verdict failed and exits non-zero.
 */
struct AgentParty: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "party", abstract: "Convene an advisor poll: fan the message out to advisor seats in turn, collect verdicts.")

    @Argument(help: "The party name, e.g. main-five.")
    var party: String

    @Argument(help: "The convening message (the task the council reviews).")
    var message: String

    @Option(name: .long, help: "Shared conductor round deadline in seconds. Default 600.")
    var deadline: Double?

    @Option(name: .long, help: "Quest to log the round to (the quest records' log operation).")
    var quest: String?

    /// ONE FIX (ci-freeze-diagnostic): the party command's rune-round teardown —
    /// after a council round through the process-local rune backend, tear down
    /// the sessions the round's harness owns, one kill per advisor, best effort:
    /// an error is honest and never masks the round's result, so the round's
    /// caller reaches this from a defer-style cleanup that covers both the
    /// round's return and its throw. The herdr leg keeps today (herdr terminals
    /// persist; the suite's stop step owns them).
    ///
    /// The kill goes through the TobKit conductor-facing generic seam
    /// (`AgentCommandHarness.kill(harness:session:)` over the harness trait) so
    /// the teardown is one backend call per advisor, best effort, honest, and
    /// never masks the round's result.

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let store = PartyFileStore(root: PartyFileStore.partyStoreRoot(env: env["TOB_PARTIES"]))
        let file: PartyFile?
        do {
            file = try store.load(name: party)
        } catch {
            FileHandle.standardError.write(Data("agent party: party file \(party) is unreadable at \(store.rootURL.path)\n".utf8))
            throw ExitCode(1)
        }
        guard let file else {
            FileHandle.standardError.write(Data("agent party: no party file named \(party) at \(store.rootURL.path) (cast one with: tob party cast --party \(party))\n".utf8))
            throw ExitCode(1)
        }

        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        let advisors = CouncilFanout.advisors(in: file, seats: seats)
        guard !advisors.isEmpty else {
            FileHandle.standardError.write(Data("agent party: party \(party) names no advisor seats to convene (the council needs at least one advisor-role seat)\n".utf8))
            throw ExitCode(1)
        }

        // The council harness is resolved the way the agent verbs resolve theirs:
        // the advisors' backend comes from their `harness` bindings (an explicit
        // `rune`/`rune-shell` binding, or the Herdr-absent default — REQ-core-42)
        // and one harness serves the round; a mixed party refuses honestly. The
        // ONE FIX: this command built the Herdr harness unconditionally, so a
        // rune-leg round still convened through herdr — the poll left herdr
        // terminals alive and the suite's stop step failed its all-gone assertion.
        let backend: String
        do {
            backend = try AgentCommandHarness.councilBackendKind(for: advisors, environment: env)
        } catch {
            FileHandle.standardError.write(Data("agent party: \(error)\n".utf8))
            throw ExitCode(1)
        }
        // REQ-core-45: the advisors' council memory store (overridable for tests).
        let memory = CouncilFanout.CouncilMemory(
            root: URL(fileURLWithPath: env["TOB_ADVISOR_MEMORY"] ?? kit.homeDirectory.appendingPathComponent(".local/share/tob/advisors", isDirectory: true).path)
        )
        let roundMemory = memory
        let roundMessage = message
        let roundDeadlineOverride = deadline
        let round: CouncilFanout.CouncilRoundOutcome
        switch backend {
        case "rune":
            // Daemon-owned rune sessions (REQ-daemon-1 / REQ-core-52, Leif's
            // scope approval): when the tob daemon is resident, the round's
            // rune sessions are launched through the daemon — the daemon holds
            // the RuneHarness and the PTY children — so they survive this
            // conductor process and a later tob command reads or stops them by
            // asking the daemon. No owning-process teardown: the sessions
            // belong to the daemon, not to this process. When the daemon is
            // absent the round keeps today's process-local backend with
            // owning-process teardown — said once on stderr so the fallback is
            // honest.
            // Load the daemon config so the conductor probes the SAME socket path the
        // daemon binds (a custom [daemon] state_directory must not silently
        // downgrade the round to process-local rune sessions).
        let runeSocket = DaemonCore.runeSocketURL(env: env, config: try? DaemonConfig.load(env: env))
            if DaemonRuneTransport.isAvailable(socketURL: runeSocket) {
                let proxy = DaemonRuneProxy(socketURL: runeSocket)
                // A re-cast round must not leak the previous round's children
                // inside the daemon: best effort, stop each advisor's
                // spawn-name session before the launch (an unknown session is
                // the daemon's honest refusal, ignored here).
                for advisor in advisors {
                    try? proxy.kill(AgentCommandHarness.spawnName(for: advisor.seat))
                }
                round = try await CouncilFanout.runCouncil(
                    harness: proxy,
                    advisors: advisors,
                    message: message,
                    roundDeadline: Date().addingTimeInterval(CouncilFanout.roundDeadlineSeconds(for: deadline)),
                    verdictsRoot: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory),
                    roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: deadline),
                    memory: memory
                )
                print("council \(party): the round's rune sessions are daemon-owned (tob daemon) — read one: tob daemon rune read <session>; stop one: tob daemon rune stop <session>")
            } else {
                FileHandle.standardError.write(Data("agent party: the tob daemon is absent — the round's rune sessions run process-local and will not survive this process (start the daemon with: tob daemon run)\n".utf8))
                // The all-rune party without the daemon keeps today's
                // process-local shape: one RuneHarness serves the round (the
                // owning process tears its rune sessions down before it exits).
                let harness = try AgentCommandHarness.makeRuneBackendHarness(for: advisors[0].seat)
                round = try await AgentCommandHarness.runRuneCouncilOwningTeardown(harness: harness, advisors: advisors) {
                    try await CouncilFanout.runCouncil(
                        harness: harness,
                        advisors: advisors,
                        message: roundMessage,
                        roundDeadline: Date().addingTimeInterval(CouncilFanout.roundDeadlineSeconds(for: roundDeadlineOverride)),
                        verdictsRoot: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory),
                        roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: roundDeadlineOverride),
                        memory: roundMemory
                    )
                }
            }
        case "herdr":
            // The all-herdr party keeps today's HerdrHarness.
            let harness = try AgentCommandHarness.makeHerdrHarness(for: advisors[0].seat, kit: kit, environment: env)
            round = try await CouncilFanout.runCouncil(
                harness: harness,
                advisors: advisors,
                message: message,
                roundDeadline: Date().addingTimeInterval(CouncilFanout.roundDeadlineSeconds(for: deadline)),
                verdictsRoot: HarnessSessionStore.sessionStoreRoot(env: env["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory),
                roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: deadline),
                memory: memory
            )
        default:
            throw AgentDrivingError.unimplementedHarness(seat: advisors[0].seat.name, harness: advisors[0].seat.harness)
        }

        let questsRoot = Quest.questsRoot(env: env["TOB_QUESTS"], home: kit.homeDirectory)
        if let quest, !quest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let note = CouncilFanout.roundNote(party: party, message: message, verdicts: round.verdicts, timedOut: round.timedOut)
            let content = try Quest.log(root: questsRoot, questId: quest, note: note)
            print(content.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        print("council \(party): \(round.verdicts.count) verdict(s) from \(advisors.count) advisor(s)")
        for verdict in round.verdicts {
            print("  \(verdict.seat): \(verdict.verdictKey)")
        }
        if let line = CouncilFanout.disagreementLine(for: round.verdicts) {
            print(line)
        }
        if !round.timedOut.isEmpty {
            print("council \(party): timed out (honest outcomes recorded, no verdict invented): \(round.timedOut.joined(separator: ", "))")
        }
        if !round.errors.isEmpty {
            let reasons = zip(round.errors, round.errorReasons).map { "\($0): \($1)" }.joined(separator: "; ")
            print("council \(party): errors (recorded honestly, the round continued): \(reasons)")
        }
        // The ledger write refused for a verdict is never silent: print it the
        // way errors print, so a refused review_verdict row is visible and the
        // exit stays honest.
        if !round.ledgerErrors.isEmpty {
            print("council \(party): ledger errors (verdicts recorded, their review_verdict rows refused): \(round.ledgerErrors.joined(separator: "; "))")
        }
        if round.verdicts.isEmpty {
            // An advisor poll has no decision and no lead turn: a round that
            // produced no verdict failed — nothing was dispatched from it.
            if let quest, !quest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let note = CouncilFanout.roundNote(party: party, message: message, verdicts: round.verdicts, timedOut: round.timedOut)
                let content = try Quest.log(root: questsRoot, questId: quest, note: note)
                print(content.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            FileHandle.standardError.write(Data("agent party: advisor poll \(party): no advisor produced a verdict; the round failed and nothing was dispatched\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct AgentCouncil: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "council",
        abstract: "Convene an advisor poll: fan the message out to advisor seats in turn, collect verdicts.",
        subcommands: [AgentParty.self]
    )
}

/// SOURCE 1 + SOURCE 2 (xp-sources-1): the tob-side award recorder for one quest
/// settle turn — the ledger the tob-only writer appends under, the witness the
/// row attests and the pay the witnessed-turn rule allows.
