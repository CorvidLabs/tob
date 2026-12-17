import Foundation

/**
 * The `herdr` backend for the conductor-facing `Harness` trait — shells out to
 * the native `hc` (Herdr Core) binary, per the approved design's corrected hc
 * 0.1.22 mapping (docs/DESIGN-harness-layer.md §3.1, REQ-core-24).
 *
 * Verified against the installed `hc` 0.1.22 on this machine (2026-11-25):
 * - `hc run [--bg] [--name <N>] [--cwd <CWD>] [--json] <cmd|template> <task>` —
 *   `run` times out after 180 s by default (`--timeout S`), prints
 *   `[hc] still running as t3` and exits 124 while keeping the program alive.
 * - `hc send <t> <text> [--timeout S]` — text is **positional**, there is no
 *   `--text` flag; the submit returns the turn and the settle is observed by the
 *   backend through `hc wait <t> --json [--timeout S]`, so the conductor-side
 *   deadline the caller passes bounds the wait.
 * - `hc read <t> --json` → `{complete, how, text, why}`.
 * - `hc wait <t> [--timeout S]` — **no `--turn` option**; per-turn outcomes come
 *   from `send --wait` or from what the backend observed.
 * - `hc ls --json` → `{hidden_finished, machines, terminals}`.
 * - `hc kill <t> --json` → `{stopped}`.
 * - Errors: `{error: {kind, message, hint}}` on stderr; exit codes include 3
 *   `not_found`, 7 `needs_target`, 9 `blocked`, 10 `status_mismatch`, 11 `finished`.
 */
public enum HarnessError: Error, Equatable, CustomStringConvertible {
    case hcExitedNonZero(executable: String, exitCode: Int32, output: String)
    case decodingFailed(executable: String, arguments: [String], output: String)

    public var description: String {
        switch self {
        case .hcExitedNonZero(let executable, let exitCode, let output):
            return "harness: hc \(executable) exited \(exitCode): \(output)"
        case .decodingFailed(let executable, let arguments, let output):
            return "harness: could not decode hc \(executable) \(arguments.joined(separator: " ")) output: \(output)"
        }
    }

    /// Whether this hc failure is the backend's not_found (REVIEW-q142 F5):
    /// a typoed or gone target (`hc` exits 3 with
    /// `{"error":{"kind":"not_found"…}}`). The command layers map it to a
    /// plain TOB-6 refusal line instead of passing the raw JSON blob through.
    public static func isNotFound(_ error: Error) -> Bool {
        if case HarnessError.hcExitedNonZero(_, _, let output) = error {
            return output.contains("not_found")
        }
        return false
    }
}

/// The `herdr` backend: a `Harness` that shells out through the `HcClient`.
public final class HerdrHarness: Harness, @unchecked Sendable {
    public let client: HcClient
    public let environment: [String: String]
    public let sendTimeout: TimeInterval?
    /// The cross-process session store the outcome records are written to and
    /// read back from (party-cast-1 build step 2): one record per session under
    /// the tob sessions root, so a turn settled by a previous tob process is
    /// still answerable when the one-shot conductor command that settled it has
    /// exited.
    public let sessionStore: HarnessSessionStore

    private let queue = DispatchQueue(label: "tob.herdrharness")

    /// Launch outcome per session address (a launch handle whose turn is nil).
    private var launchOutcomes: [String: Outcome] = [:]
    /// Send-turn outcome per session address, keyed by turn number.
    private var turnOutcomes: [String: [Int: Outcome]] = [:]
    /// Turns this process itself submitted (`send`) or launched (`spawn`) and
    /// has not observed yet — the conductor's own live round (F4). `hc` may
    /// number a turn's settle independently of the send response's turn (a
    /// fresh session's first send can report the banner turn while the settle
    /// lands one turn later), so a wait on the process's own unobserved round
    /// still observes the backend live through that one-turn drift; a *later*
    /// invocation asking about that turn once the terminal has advanced gets
    /// the honest recorded `.unobserved` instead of the current state.
    private var liveRoundTurns: [String: Set<Int>] = [:]

    public init(client: HcClient, environment: [String: String] = ProcessInfo.processInfo.environment, sendTimeout: TimeInterval? = nil, sessionStore: HarnessSessionStore? = nil) {
        self.client = client
        self.environment = environment
        self.sendTimeout = sendTimeout
        self.sessionStore = sessionStore ?? HarnessSessionStore(root: HarnessSessionStore.sessionStoreRoot(env: environment["TOB_SESSIONS"], home: HarnessSessionStore.homeDirectory))
    }

    public typealias SessionID = String
    public typealias TurnHandle = HarnessTurn
    public typealias Transcript = HarnessTranscript
    public typealias SpawnOptions = HarnessSpawnOptions

    // MARK: - spawn

    public func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        let opts = options ?? HarnessSpawnOptions()
        var args: [String] = ["run"]
        if opts.background { args.append("--bg") }
        args.append("--json")
        if let cwd { args += ["--cwd", cwd.path] }
        if let name, !name.isEmpty { args += ["--name", name] }
        // q-14-2: the task family's --rm rides through to `hc run --rm` (the
        // terminal is removed right after the program exits); the default
        // (false) keeps every existing launch byte-identical.
        if opts.rm { args.append("--rm") }
        if let template = opts.template, !template.isEmpty { args += [template, task] } else { args += [task] }

        let result = try client.run(args, cwd: cwd, environment: environment, timeout: opts.timeout)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }

        let decoded = try JSONDecoder().decode(HarnessRunResult.self, from: Data(result.standardOutput.utf8))
        guard let sessionID = decoded.address else {
            throw HarnessError.decodingFailed(executable: client.executable, arguments: args, output: result.standardOutput)
        }

        let plan = Self.launchPlan(from: decoded)
        var outcome = plan.outcome
        // Review of the round-4 fix: the run payload itself may not carry any
        // blocked shape (the live evidence was an `hc get` capture). On a
        // refused launch with no blocked shape, ask the terminal directly
        // before settling an error — a trust-blocked terminal must settle
        // `.blocked` (exit 9), never exit 1.
        if case .error = outcome, decoded.firstMessage?.sent == false {
            if Self.terminalIsBlocked(client: client, session: sessionID, environment: environment) {
                outcome = .blocked
            }
        }

        try sessionStore.saveLaunch(session: sessionID, outcome: outcome, turn: plan.turn)

        queue.sync { () -> Void in
            if let outcome { self.launchOutcomes[sessionID] = outcome }
        }
        if let turnNumber = plan.turn {
            // The launch turn is this process's own live round (F4): a wait on
            // it observes the backend live, even through a one-turn settle drift.
            markLiveRound(session: sessionID, turn: turnNumber)
        }

        return (sessionID, HarnessTurn(session: sessionID, turn: plan.turn))
    }

    // MARK: - send

    public func send(_ session: SessionID, text: String) throws -> TurnHandle {
        // Submit only (agent-safety-1 scope 1, B3): the settle lives in `wait`,
        // which owns the conductor-side deadline, so a shared round deadline
        // bounds the whole round rather than the backend's default wait timeout.
        var args: [String] = ["send", session, text]
        if let sendTimeout { args += ["--timeout", "\(Int(sendTimeout))"] }
        // A just-launched template session answers `send` with exit 5 "still
        // starting" until its launch settles (caught live: the first send to a
        // fresh session failed in seconds). Retry with a short backoff — the
        // text goes out exactly once, on the first accepted attempt — until the
        // send deadline is spent.
        let deadline = Date().addingTimeInterval(sendTimeout ?? 30)
        var result: Shell.Result
        while true {
            result = try client.run(args, environment: environment, timeout: sendTimeout)
            if result.exitCode == 0 { break }
            let output = result.standardOutput + result.standardError
            let stillStarting = result.exitCode == 5 && output.contains("still starting")
            if stillStarting, Date() < deadline {
                Thread.sleep(forTimeInterval: 2)
                continue
            }
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: output)
        }
        let decoded: HarnessSendResult
        do {
            decoded = try JSONDecoder().decode(HarnessSendResult.self, from: Data(result.standardOutput.utf8))
        } catch {
            throw HarnessError.decodingFailed(executable: client.executable, arguments: args, output: result.standardOutput)
        }
        let turn = decoded.turn
        // The sent turn is this process's own live round (F4): until a wait
        // observes it, its handle belongs to the sending round.
        markLiveRound(session: session, turn: turn)
        return HarnessTurn(session: session, turn: turn)
    }

    // MARK: - read

    public func read(_ session: SessionID) throws -> Transcript {
        try readTranscript(session, lines: nil)
    }

    /// The user-facing read (q-14-2, `tob agent <name> read --lines N` /
    /// `tob task read <t> --lines N`): `hc read --lines N` adds N lines of
    /// history above the screen. nil (or a non-positive count) keeps the
    /// trait read's screen-only shape byte-identical — the old input still
    /// reads the old way.
    public func read(_ session: String, lines: Int?) throws -> Transcript {
        try readTranscript(session, lines: lines)
    }

    private func readTranscript(_ session: String, lines: Int?) throws -> Transcript {
        var args: [String] = ["read", session, "--json"]
        if let lines, lines > 0 { args += ["--lines", "\(lines)"] }
        let readResult = try client.run(args, environment: environment)
        guard readResult.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: readResult.exitCode, output: readResult.standardOutput + readResult.standardError)
        }
        let decoded = try JSONDecoder().decode(HarnessReadResult.self, from: Data(readResult.standardOutput.utf8))

        let getResult = try client.run(["get", session, "--json"], environment: environment)
        var status: HarnessStatus? = nil
        if getResult.exitCode == 0 {
            if let terminal = try? JSONDecoder().decode(HarnessTerminal.self, from: Data(getResult.standardOutput.utf8)) {
                status = Self.status(from: terminal.status?.state)
            }
        }

        return HarnessTranscript(
            sessionID: session,
            status: status,
            text: decoded.text,
            complete: decoded.complete,
            how: decoded.how,
            why: decoded.why
        )
    }

    // MARK: - session-level observation and control (q-14-2)

    /// `hc ls --all --json`: live AND finished terminals — the discovery the
    /// `tob agents --all` view and the seat `rm` verb read from. The trait's
    /// `ls()` (live only) is unchanged.
    public func lsAll() throws -> [SessionRef] {
        let result = try client.run(["ls", "--all", "--json"], environment: environment)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
        let decoded = try JSONDecoder().decode(HarnessListResult.self, from: Data(result.standardOutput.utf8))
        return Self.refs(from: decoded)
    }

    /// The session-level wait (q-14-2, `tob agent <name> wait` / `tob task
    /// wait`): `hc wait <t>` — "wait until it stops working" — for a session
    /// this process never sent a turn to. The mapped typed outcome rides
    /// beside the raw settle fields (`ended`, the child's `exit_code`) the
    /// user-facing commands compose honest messages and exit codes from.
    /// The conductor-side process bound covers hc's own wait plus a margin so
    /// hc's timeout answer arrives before the bound kills the process.
    public func waitIdle(_ session: String, timeout: TimeInterval?) throws -> HarnessSessionWait {
        var args: [String] = ["wait", session, "--json"]
        if let timeout { args += ["--timeout", "\(Int(timeout))"] }
        let result = try client.run(args, environment: environment, timeout: timeout.map { $0 + 30 })
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
        let decoded = try JSONDecoder().decode(HarnessWaitResult.self, from: Data(result.standardOutput.utf8))
        // REVIEW-q142 F4: at the SESSION level an idle terminal is a settled
        // answer, not an unobserved turn. "Wait until it stops working": a
        // session hc reports as idle has stopped working, and the promise the
        // agent/task surfaces make is that it answers at once with `.done`.
        // The turn-level mapping (working/idle -> unobserved) is kept for the
        // turn waits, where idle means "this turn's outcome is unknown".
        let mapped = Self.outcome(from: decoded, turn: nil)
        let sessionOutcome: Outcome
        if mapped == .unobserved, decoded.ended == true, decoded.status == "idle" {
            sessionOutcome = .done
        } else {
            sessionOutcome = mapped
        }
        return HarnessSessionWait(
            outcome: sessionOutcome,
            ended: decoded.ended ?? false,
            exitCode: decoded.exitCode,
            status: decoded.status,
            reason: decoded.reason
        )
    }

    /// The stop-key interrupt (q-14-2, `tob agent <name> interrupt`): `hc
    /// interrupt <t>` presses the stop key and reports what happened — the
    /// session keeps running, only the current turn stops (`agent stop` is the
    /// blunt teardown). hc's own watch bound (default 10s) applies unless the
    /// caller bounds it; the conductor-side process bound covers it plus a
    /// margin.
    public func interrupt(_ session: String, timeout: TimeInterval? = nil) throws -> HarnessInterrupt {
        var args: [String] = ["interrupt", session, "--json"]
        if let timeout { args += ["--timeout", "\(Int(timeout))"] }
        let result = try client.run(args, environment: environment, timeout: (timeout ?? 10) + 30)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
        let decoded = try JSONDecoder().decode(HarnessInterruptPayload.self, from: Data(result.standardOutput.utf8))
        return HarnessInterrupt(outcome: decoded.outcome, key: decoded.key)
    }

    /// Remove a FINISHED terminal (q-14-2, `tob task rm <t>` / `tob agent
    /// <name> rm`): `hc rm <t> --json`. hc refuses a live one and the refusal
    /// passes through unchanged — stop it first.
    public func remove(_ session: String) throws {
        let result = try client.run(["rm", session, "--json"], environment: environment)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
    }

    // MARK: - wait

    public func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        if turn.turn == nil {
            let recorded = queue.sync { () -> Outcome? in
                return launchOutcomes[turn.session]
            }
            if let recorded { return recorded }
            // Cross-process: a launch outcome recorded by a previous tob process
            // for this session is the answer; a session with no record launches
            // without a turn (.noTurn).
            return try sessionStore.load(session: turn.session)?.launchOutcome ?? .noTurn
        }
        let existing: Outcome? = queue.sync { () -> Outcome? in
            return turnOutcomes[turn.session]?[turn.turn!]
        }
        if let existing { return existing }
        // Cross-process: a turn outcome recorded by a previous tob process for
        // this turn is the recorded answer; retrying reads it without resending.
        if let outcome = try sessionStore.load(session: turn.session)?.outcome(forTurn: turn.turn!) {
            queue.sync { () -> Void in
                if turnOutcomes[turn.session] == nil { turnOutcomes[turn.session] = [:] }
                turnOutcomes[turn.session]?[turn.turn!] = outcome
            }
            return outcome
        }
        let askedTurn = turn.turn!
        // F4 (v0.4.0 review): a turn no tob process waited on is `.unobserved`
        // — the typed outcome says so instead of guessing. When the backend
        // reports the session's current turn past the asked turn and this
        // process did not submit the asked turn as its own live round, `hc wait`
        // would settle on the terminal's *current* state and attribute it to a
        // turn that passed without tob ever observing it — the reconnect case's
        // fabrication ("a second tob invocation asks about a past turn and gets
        // the recorded result, not the terminal's current state"). Record and
        // return the honest `.unobserved` for that exact turn. The live round
        // (this process's own send/spawn, unsettled) still observes, through a
        // one-turn settle drift at most.
        if let current = (try? self.latestTurn(turn.session)) ?? nil, current > askedTurn,
           !(self.isLiveRound(session: turn.session, turn: askedTurn) && current <= askedTurn + 1) {
            let honest = Outcome.unobserved
            queue.sync { () -> Void in
                if self.turnOutcomes[turn.session] == nil { self.turnOutcomes[turn.session] = [:] }
                self.turnOutcomes[turn.session]?[askedTurn] = honest
            }
            try sessionStore.saveTurn(session: turn.session, turn: askedTurn, outcome: honest)
            return honest
        }
        // No tob process ever settled this turn (no spawn/send settle reached
        // it): the honest answer is `.unobserved`, never an invented state — so
        // ask the backend, honouring the conductor-side deadline (B3).
        let outcome = try self.observeTurn(for: turn, timeout: timeout)
        // hc numbers the settle turn independently of the send response's turn
        // (a fresh session's first send can report the banner turn 0 while the
        // settle lands on turn 1). If this wait timed out and the backend says
        // the session has advanced past the asked turn, observe the advanced
        // turn before reporting the timeout (caught live in the unfreeze demo).
        if case .error(let reason) = outcome, reason.hasPrefix("timed out waiting for turn"),
           let latest = try self.latestTurn(turn.session), latest > turn.turn! {
            let advanced = HarnessTurn(session: turn.session, turn: latest)
            if let recorded = try sessionStore.load(session: turn.session)?.outcome(forTurn: latest) {
                return recorded
            }
            return try self.observeTurn(for: advanced, timeout: timeout)
        }
        return outcome
    }

    /// The backend's current turn for a session (hc get), nil when unknown.
    private func latestTurn(_ session: SessionID) throws -> Int? {
        let result = try client.run(["get", session, "--json"], environment: environment)
        guard result.exitCode == 0,
              let terminal = try? JSONDecoder().decode(HarnessTerminal.self, from: Data(result.standardOutput.utf8)) else { return nil }
        return terminal.turn
    }

    /// Settle a send turn through the backend (`hc wait <t> --json`), honouring
    /// the conductor-side deadline, and record the observed outcome for the turn.
    /// Retrying on the same handle never resends: the recorded outcome is the
    /// answer.
    private func observeTurn(for turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        var args: [String] = ["wait", turn.session, "--json"]
        if let timeout { args += ["--timeout", "\(Int(timeout))"] }
        let result: Shell.Result
        let outcome: Outcome
        do {
            result = try client.run(args, environment: environment, timeout: timeout)
            guard result.exitCode == 0 else {
                throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
            }
            let decoded = try JSONDecoder().decode(HarnessWaitResult.self, from: Data(result.standardOutput.utf8))
            outcome = Self.outcome(from: decoded, turn: turn.turn)
        } catch let error as HarnessError {
            if case HarnessError.hcExitedNonZero(let executable, let exitCode, let output) = error {
                if output.contains("not_found") {
                    // The terminal is gone: nothing was ever observed for this
                    // turn, so the honest answer is `.unobserved` — recorded for
                    // the session (F4: a turn no tob process waited on records
                    // `.unobserved`), so a later invocation reads the recorded
                    // answer back instead of observing again.
                    if let turnNumber = turn.turn {
                        queue.sync { () -> Void in
                            if self.turnOutcomes[turn.session] == nil { self.turnOutcomes[turn.session] = [:] }
                            self.turnOutcomes[turn.session]?[turnNumber] = .unobserved
                        }
                        try sessionStore.saveTurn(session: turn.session, turn: turnNumber, outcome: .unobserved)
                    }
                    return .unobserved
                }
                throw HarnessError.hcExitedNonZero(executable: executable, exitCode: exitCode, output: output)
            }
            throw error
        }
        // An unobserved answer is not an observed outcome: persisting it would
        // shadow every later wait on this turn (the recorded answer replays
        // without asking hc again). Only observed outcomes persist.
        if outcome != .unobserved {
            queue.sync { () -> Void in
                if turnOutcomes[turn.session] == nil { turnOutcomes[turn.session] = [:] }
                turnOutcomes[turn.session]?[turn.turn!] = outcome
            }
            try sessionStore.saveTurn(session: turn.session, turn: turn.turn!, outcome: outcome)
        }
        return outcome
    }

    // MARK: - ls

    public func ls() throws -> [SessionRef] {
        let result = try client.run(["ls", "--json"], environment: environment)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
        let decoded = try JSONDecoder().decode(HarnessListResult.self, from: Data(result.standardOutput.utf8))
        return Self.refs(from: decoded)
    }

    /// The shared `hc ls` payload mapping (the live and --all shapes carry the
    /// same terminals list).
    static func refs(from decoded: HarnessListResult) -> [SessionRef] {
        return (decoded.terminals ?? []).compactMap { terminal -> SessionRef? in
            guard let address = terminal.address, let state = terminal.state else { return nil }
            return SessionRef(address: address, state: state, name: terminal.name, template: terminal.template)
        }
    }

    // MARK: - kill

    public func kill(_ session: SessionID) throws {
        let result = try client.run(["kill", session, "--json"], environment: environment)
        guard result.exitCode == 0 else {
            throw HarnessError.hcExitedNonZero(executable: client.executable, exitCode: result.exitCode, output: result.standardOutput + result.standardError)
        }
    }

    // MARK: - live round tracking (F4)

    /// Mark a turn as this process's own live round: submitted (`send`) or
    /// launched (`spawn`) here, not observed yet.
    private func markLiveRound(session: String, turn: Int) {
        queue.sync { () -> Void in
            if self.liveRoundTurns[session] == nil { self.liveRoundTurns[session] = [] }
            self.liveRoundTurns[session]?.insert(turn)
        }
    }

    /// Whether this process submitted or launched `turn` of `session` and has
    /// not observed it yet (F4).
    private func isLiveRound(session: String, turn: Int) -> Bool {
        queue.sync { () -> Bool in
            liveRoundTurns[session]?.contains(turn) ?? false
        }
    }

    // MARK: - mapping helpers

    /// Map a decoded `hc run --json` onto the launch handle and the outcome to
    /// record for it (design §2.1): a refused launch (`first_message.sent == false`)
    /// settles the launch handle as an error outcome carrying the refusal reason;
    /// a launched turn comes back with its turn number and no recorded launch
    /// outcome (the first send that starts work settles that turn); a plain
    /// command run has no launch turn and settles `.noTurn`.
    static func launchPlan(from decoded: HarnessRunResult) -> (turn: Int?, outcome: Outcome?) {
        var turn: Int? = nil
        var outcome: Outcome? = nil
        if let firstMessage = decoded.firstMessage {
            if firstMessage.sent == false {
                // A refused launch: turn is null, reason carries why. When the
                // refusal is the trust dialog (hc would have to type into a
                // permission dialog — never auto-answered), the honest outcome
                // is `.blocked`, not an error: `tob harness run` maps it to
                // exit 9 with the seat, session id and cwd named (Grok
                // dogfood round 3 MAJOR 2 + round 4 MAJOR B — the live
                // shape is sent:false with the terminal already blocked,
                // under EITHER shape: top-level state "blocked", or the
                // nested status.state "blocked" inside a top-level state
                // "live". The old mappings reported exit 1 (error) and
                // never reached the exit-9 branch.
                if decoded.isBlocked {
                    outcome = .blocked
                } else {
                    outcome = .error(firstMessage.reason ?? "the launch was refused")
                }
            } else if let turnNumber = firstMessage.turn {
                turn = Int(turnNumber)
            }
        }
        if outcome == nil, turn == nil {
            outcome = .noTurn
        }
        return (turn, outcome)
    }

    /// Ask the terminal itself whether it is blocked on a permission dialog
    /// (`hc get <session> --json`): top-level state or nested status.state.
    /// Any failure (hc down, unparsable) is a plain "not blocked" — the
    /// caller keeps the refusal error it already has.
    static func terminalIsBlocked(client: HcClient, session: String, environment: [String: String]) -> Bool {
        guard let result = try? client.run(["get", session, "--json"], environment: environment),
              result.exitCode == 0,
              let terminal = try? JSONDecoder().decode(HarnessTerminal.self, from: Data(result.standardOutput.utf8))
        else { return false }
        return terminal.state == "blocked" || terminal.status?.state == "blocked"
    }

    private static func status(from raw: String?) -> HarnessStatus? {
        guard let raw else { return nil }
        return HarnessStatus(rawValue: raw)
    }

    static func outcome(from waitResult: HarnessWaitResult, turn: Int?) -> Outcome {
        // A message to the caller ends the wait without `ended`. It is the
        // turn's settle only when the program's status says done; a mid-turn
        // message (progress note, question — status working) is an
        // interruption, not a settle: the honest answer is unobserved, never a
        // persisted done (qwen4 review of the 2026-12-06 bench change). A wait
        // result with no status field keeps the observed bench behaviour, where
        // the worker's final report message ended the wait.
        if waitResult.ended == false, waitResult.reason == "message" {
            switch waitResult.status {
            case "done": return .done
            case "working", "idle", "blocked": return .unobserved
            case "error": return .error("the turn reported error (message-ended wait, status error)")
            case nil: return .done
            default: return .unobserved
            }
        }
        if waitResult.ended == false { return .error("timed out waiting for turn \(turn.map(String.init) ?? "?")") }
        if let reason = waitResult.reason {
            switch reason {
            case "exit":
                // A turn whose child exited: a non-zero child exit is a failure,
                // not a settled done.
                if let code = waitResult.exitCode, code != 0 {
                    return .error("turn exited with code \(code)")
                }
                return .done
            case "status":
                if let status = waitResult.status {
                    switch status {
                    case "done": return .done
                    case "blocked": return .blocked
                    case "error": return .error("the turn reported error: \(status)")
                    case "working", "idle": return .unobserved
                    default: return .message(status)
                    }
                }
                return .done
            case "not_started":
                // A send that has not begun; read before deciding.
                return .unobserved
            case "output":
                // The wait is still after the send echo; not settled yet.
                return .unobserved
            default:
                return .error("hc wait ended with reason \(reason)")
            }
        }
        return .done
    }
}

// MARK: - hc JSON payloads

struct HarnessRunResult: Codable {
    struct FirstMessage: Codable {
        let sent: Bool
        let started: Bool?
        let turn: Int?
        let reason: String?

        enum CodingKeys: String, CodingKey {
            case sent
            case started
            case turn
            case reason
        }
    }

    let address: String?
    let state: String?
    let exitCode: Int?
    let firstMessage: FirstMessage?
    /// The live capture's nested program status (Grok round-4 MAJOR B):
    /// `hc get` on a trust-blocked terminal reports top-level state "live"
    /// while `status.state` carries "blocked". Optional and decoded
    /// leniently: older shapes have no status object at all.
    let status: NestedStatus?

    struct NestedStatus: Codable {
        let state: String?
    }

    /// True when the terminal is blocked by a permission dialog under either
    /// shape: the top-level state, or the nested program status.
    var isBlocked: Bool {
        state == "blocked" || status?.state == "blocked"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        address = try c.decodeIfPresent(String.self, forKey: .address)
        state = try c.decodeIfPresent(String.self, forKey: .state)
        exitCode = try c.decodeIfPresent(Int.self, forKey: .exitCode)
        firstMessage = try c.decodeIfPresent(FirstMessage.self, forKey: .firstMessage)
        // hc payloads disagree on the status type: `hc get` nests an object,
        // `hc send`/`wait` carry a plain string ("working"). Decode both;
        // anything else is "no status" (caught in PR-#112 review).
        if let nested = try? c.decodeIfPresent(NestedStatus.self, forKey: .status) {
            status = nested
        } else if let flat = try? c.decodeIfPresent(String.self, forKey: .status) {
            status = NestedStatus(state: flat)
        } else {
            status = nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case address
        case state
        case exitCode = "exit_code"
        case firstMessage = "first_message"
        case status
    }
}

struct HarnessSendResult: Codable {
    let started: Bool?
    let status: String?
    let turn: Int
    let wait: HarnessWaitResult?

    enum CodingKeys: String, CodingKey {
        case started
        case status
        case turn
        case wait
    }
}

struct HarnessWaitResult: Codable {
    let ended: Bool?
    let exitCode: Int?
    let reason: String?
    let status: String?
    let turn: Int?

    enum CodingKeys: String, CodingKey {
        case ended
        case exitCode = "exit_code"
        case reason
        case status
        case turn
    }
}

struct HarnessReadResult: Codable {
    let complete: Bool
    let how: String
    let text: String
    let why: String?

    enum CodingKeys: String, CodingKey {
        case complete
        case how
        case text
        case why
    }
}

/// The `hc interrupt --json` payload: the outcome word hc reports (stopped /
/// exited / still_working / unknown) and the key it pressed (esc for programs
/// that report status, else ctrl+c).
struct HarnessInterruptPayload: Codable {
    let outcome: String
    let key: String
}

/// The session-level wait's answer (q-14-2): the mapped typed outcome plus
/// the raw settle fields the user-facing commands compose honest messages and
/// exit codes from.
public struct HarnessSessionWait: Sendable, Equatable {
    public let outcome: Outcome
    /// Whether hc reported a settle (the terminal stopped, the child exited,
    /// or the status settled) — false when the wait bound fired first.
    public let ended: Bool
    /// The child's exit code when hc reported one.
    public let exitCode: Int?
    public let status: String?
    public let reason: String?

    public init(outcome: Outcome, ended: Bool, exitCode: Int?, status: String?, reason: String?) {
        self.outcome = outcome
        self.ended = ended
        self.exitCode = exitCode
        self.status = status
        self.reason = reason
    }
}

/// The `hc interrupt` answer as the tob surface sees it.
public struct HarnessInterrupt: Sendable, Equatable {
    /// hc's outcome word: stopped, exited, still_working or unknown.
    public let outcome: String
    /// The key hc pressed: esc or ctrl+c.
    public let key: String

    public init(outcome: String, key: String) {
        self.outcome = outcome
        self.key = key
    }
}

struct HarnessTerminal: Codable {
    let address: String?
    let state: String?
    let status: HarnessStatusPayload?
    let name: String?
    let template: String?
    let turn: Int?

    enum CodingKeys: String, CodingKey {
        case address
        case state
        case status
        case name
        case template
        case turn
    }
}

struct HarnessStatusPayload: Codable {
    let state: String?

    enum CodingKeys: String, CodingKey {
        case state
    }

    init(from decoder: Decoder) throws {
        // hc ls reports status as either an object {"state": …} or a plain
        // string ("working") depending on the terminal's state — accept both
        // (caught live: agent stop decoded a string status and failed).
        let container = try decoder.singleValueContainer()
        if let object = try? container.decode([String: String].self) {
            state = object["state"]
        } else if let text = try? container.decode(String.self) {
            state = text
        } else {
            state = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(state)
    }
}

struct HarnessListResult: Codable {
    let terminals: [HarnessTerminal]?
    let hiddenFinished: Int?

    enum CodingKeys: String, CodingKey {
        case terminals
        case hiddenFinished = "hidden_finished"
    }
}
