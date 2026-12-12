import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
import RuneCore

/**
 * The `rune` backend for the conductor-facing `Harness` trait — the Swift port
 * of the Ruby rune's harness (docs/DESIGN-rune-swift-port.md; DESIGN-harness-layer.md
 * §3.2; the Ruby ground truth at `~/Development/CorvidLabs/work/rune-swift-design`,
 * `lib/rune/session/`).
 *
 * Backend concept: a **local PTY child** — the driven agent CLI inside a PTY
 * owned by the session's supervisor, exactly the Ruby's own process model (the
 * rune process owns the PTY master; a detached supervisor owns it afterwards;
 * every CLI call is a short-lived client). The conductor-facing facade here
 * manages named sessions through that backend:
 *
 * - **spawn / manage sessions by name** — one `RuneSession` per session id, the
 *   id the conductor named (or a rune codename), started as a real PTY child.
 * - **command routing** — the task a launch names becomes the session's first
 *   send (the launch turn handle is that send's settle reply, design §3.2); later
 *   sends settle through the ported send-and-settle rules (idle / quiet
 *   `settle_ms`, `--wait-for-regex`, child exit, timeout).
 * - **transcript retrieval** — the bounded clean transcript + the structured
 *   status the conductor reads back.
 * - **cleanup** — teardown stops the PTY child through the harness seam.
 *
 * The seam for a future **remote** backend stays open here (the backend choice is
 * the facade's, behind the trait) without building the remote backend now.
 */
public final class RuneHarness: Harness, @unchecked Sendable {
    public typealias SessionID = String
    public typealias TurnHandle = HarnessTurn
    public typealias Transcript = HarnessTranscript
    public typealias SpawnOptions = HarnessSpawnOptions

    public let sessionStore: HarnessSessionStore?

    /// The Herdr-core-style templates directory this backend resolves seat
    /// agent runtimes from (the Herdr install's own template home, mirrored in
    /// the tob repo's `herdr-templates/`): `<home>/.config/herdr-core/templates`.
    /// Injectable for tests; the `HOME`-derived default in production.
    public let templatesHome: URL
    /// The repo mirror this backend falls back to when the templates home has
    /// no copy of a template (the tob repo's `herdr-templates/`): `nil` means
    /// no mirror (home only). Injectable for tests; the workspace-derived
    /// default in production.
    public let templatesMirror: URL?

    private let queue = DispatchQueue(label: "tob.runeharness")
    private var sessions: [String: RuneSession] = [:]
    /// Sessions this backend already tore down (the first kill reaps the child
    /// through the bounded stop): a second kill on the same session is a no-op
    /// success, never a re-signal of a reaped pid (REQ-core-42).
    private var stoppedSessions: Set<String> = []
    private var launchTasks: [String: String] = [:]
    /// The template body for each pending agent-runtime launch task (REQ-core-54):
    /// the body is the session's first send, the task the second — mirroring
    /// Herdr's template dispatch, which delivers the body as the agent's first
    /// message. An empty body (a template with no body) sends the task only.
    private var launchBodies: [String: String] = [:]
    private var launchOutcomes: [String: Outcome] = [:]
    /// Sessions whose launch command is an agent runtime (a template or a
    /// resolved runtime argv), not a shell command: a runtime boots a TUI that
    /// must be up before the task text is typed into it, so the launch-task
    /// delivery waits for boot quiet first (the 2026-12-06 bench caught the
    /// missing wait: the task was typed into a booting pi, the boot output's
    /// own quiet settled the launch as a false done, and the child died with
    /// the owning process before doing any work).
    private var agentRuntimeSessions: Set<String> = []
    private var turnOutcomes: [String: [Int: Outcome]] = [:]
    private var nextTurn: [String: Int] = [:]
    /// The last turn that settled on each session: session id → whether that
    /// turn settled (the settle evidence behind a settled turn, quest-done-
    /// follows-evidence). Absent while the session's turns have not settled;
    /// recorded when a send — or a task-bearing launch task — settles, cleared
    /// when it does not, so the transcript's `complete` answers from the
    /// session's latest turn, not from an older one.
    private var lastTurnSettledBySession: [String: Bool] = [:]

    public init(sessionStore: HarnessSessionStore? = nil, templatesHome: URL? = nil, templatesMirror: URL? = nil) {
        self.sessionStore = sessionStore
        self.templatesHome = templatesHome ?? TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment).appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        self.templatesMirror = templatesMirror ?? TemplateBodyLoader.mirrorDirectory(in: ProcessInfo.processInfo.environment)
    }

    // MARK: - spawn

    /**
     * Spawn a named session on the local PTY backend and return the launch
     * handle. A task-less launch (a plain command run, or the seat's resolved
     * agent runtime before its first turn) returns a turn-less launch handle
     * (`.noTurn`); a task-bearing launch returns the handle of the first send —
     * the task — whose settle the backend records for the launch.
     *
     * A task-bearing launch whose options carry a template (or a resolved
     * runtime) launches the template's agent runtime via that argv — the runtime
     * is exec'd directly, with NO task text in the launch — and the task is
     * delivered as the session's first send once the runtime is up (an agent
     * runtime reads its turns from the PTY like the driven CLI does; the launch
     * itself must never wrap task prose in a shell). A missing runtime or a
     * command-less template refuses honestly instead of falling back to
     * `sh -c <prose>`.
     */
    public func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        let trimmedName = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let sessionID = trimmedName.isEmpty ? Self.freshSessionID() : trimmedName
        let taskText = task.trimmingCharacters(in: .whitespacesAndNewlines)
        // The launch command: a task-less launch runs no task text (the plain
        // command run, or the seat's resolved agent runtime before its first
        // turn); a task-bearing launch runs the task — the resolved runtime argv
        // for a template-backed agent launch, else the task as a shell command.
        let command: [String]
        var isAgentRuntime = false
        /// The template body for a template-backed launch (REQ-core-54): the
        /// agent's first message, the task the second.
        var body: String?
        if taskText.isEmpty {
            if let runtime = options?.runtime, !runtime.isEmpty { command = runtime; isAgentRuntime = true }
            else if let template = options?.template, !template.isEmpty { command = try AgentCommandHarness.runtimeArgv(forTemplate: template, templatesHome: templatesHome, environment: ProcessInfo.processInfo.environment, seat: trimmedName); isAgentRuntime = true }
            else { command = ["/bin/sh", "-c", ""] }
        } else if let runtime = options?.runtime, !runtime.isEmpty {
            command = runtime
            isAgentRuntime = true
        } else if let template = options?.template, !template.isEmpty {
            command = try AgentCommandHarness.runtimeArgv(forTemplate: template, templatesHome: templatesHome, environment: ProcessInfo.processInfo.environment, seat: trimmedName)
            isAgentRuntime = true
            body = try TemplateBodyLoader.body(forTemplate: template, templatesHome: templatesHome, mirror: templatesMirror, seat: trimmedName)
        } else {
            command = Self.launchCommand(for: taskText)
        }
        var sessionTag = sessionID
        if let requested = options?.sessionTag, !requested.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sessionTag = requested.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let session = RuneSession(name: sessionID, command: command, cwd: cwd, sessionTag: sessionTag)
        let launch = session.start()
        guard launch.status == .ok else {
            throw RuneHarnessError.launchFailed(sessionID: sessionID, error: launch.error ?? "the launch failed")
        }
        queue.sync {
            sessions[sessionID] = session
            if isAgentRuntime { agentRuntimeSessions.insert(sessionID) }
            // The new child replaces any teardown record for this id: a respawn
            // of a deterministic session id (the tob-owned spawn name) after a
            // kill must not stay shadowed by the previous teardown's stopped
            // entry, or the next kill on the fresh child is a vacuous no-op while
            // the new child keeps running.
            stoppedSessions.remove(sessionID)
        }

        if taskText.isEmpty {
            queue.sync { launchOutcomes[sessionID] = .noTurn }
            saveLaunch(session: sessionID, outcome: .noTurn, turn: nil)
            return (sessionID, HarnessTurn(session: sessionID, turn: nil))
        }
        queue.sync { launchTasks[sessionID] = task; launchBodies[sessionID] = body }
        saveLaunch(session: sessionID, outcome: nil, turn: nil)
        return (sessionID, HarnessTurn(session: sessionID, turn: nil))
    }

    // MARK: - send

    /**
     * Send one turn's text and settle it through the backend's send-and-settle
     * rules (quiet settle after `settle_ms`, `--wait-for-regex` bounded to the
     * ported match budget, child exit, conductor-side deadline). The observed
     * outcome is recorded for the turn, so retrying a wait never resends.
     */
    public func send(_ session: SessionID, text: String) throws -> TurnHandle {
        let sessionObject = try liveSessionObject(for: session)
        let reply = try sessionObject.send(
            text: text,
            settleMs: RuneSession.defaultSettleMs,
            timeoutMs: RuneSession.defaultTimeoutMs,
            waitForRegex: nil,
            noWait: false,
            noNewline: false
        )
        guard reply.status == .ok else {
            throw RuneHarnessError.sendFailed(session: session, error: reply.error ?? "the send did not settle")
        }
        let turn = (queue.sync { nextTurn[session] ?? 0 }) + 1
        queue.sync {
            nextTurn[session] = turn
        }
        let outcome = Self.outcome(from: reply.data ?? [:], session: sessionObject, turn: turn)
        let settled = (reply.data?["settled"] as? Bool) ?? false
        queue.sync {
            if turnOutcomes[session] == nil { turnOutcomes[session] = [:] }
            turnOutcomes[session]?[turn] = outcome
            lastTurnSettledBySession[session] = settled
        }
        saveTurn(session: session, turn: turn, outcome: outcome)
        return HarnessTurn(session: session, turn: turn)
    }

    // MARK: - read

    /**
     * Read one session's bounded transcript: the clean text the conductor reads
     * back, with the structured status the conductor decides from. The
     * transcript is complete — `complete == true` — when the session carries a
     * settled answer: the child exited, the honest timeout fired, or the last
     * turn settled (the settled turn is the evidence the session's answer was
     * observed, quest-done-follows-evidence).
     */
    public func read(_ session: SessionID) throws -> Transcript {
        let sessionObject = try liveSessionObject(for: session)
        let text = RuneTextSanitizer.stripANSI(from: sessionObject.transcriptText)
        return HarnessTranscript(
            sessionID: session,
            status: Self.status(of: sessionObject),
            text: text,
            complete: sessionObject.childFinished || sessionObject.timedOut || lastTurnSettled(session: session),
            how: "transcript",
            why: nil
        )
    }

    // MARK: - wait

    /**
     * Wait on a turn handle: the launch handle settles the launch task (or
     * returns the recorded task-less launch outcome); a send turn returns the
     * outcome the backend recorded for it, and a turn no tob process ever settled
     * answers `.unobserved` — never an invented state.
     */
    public func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        if turn.turn == nil {
            let recordedLaunch: Outcome? = queue.sync { launchOutcomes[turn.session] }
            if let recorded = recordedLaunch { return recorded }
            if let stored = storedLaunchOutcome(for: turn.session) { return stored }
            let pendingTask: String? = queue.sync { launchTasks[turn.session] }
            if let task = pendingTask, !task.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let sessionObject = try liveSessionObject(for: turn.session)
                // An agent runtime's TUI must be up before the task is typed
                // into it: wait for boot quiet (output has arrived and stayed
                // quiet one settle window), bounded, then deliver the task.
                let isRuntime: Bool = queue.sync { agentRuntimeSessions.contains(turn.session) }
                if isRuntime {
                    try Self.awaitBootQuiet(
                        sessionObject,
                        boundSeconds: Self.bootQuietBoundSeconds(forWaitTimeout: timeout)
                    )
                    // REQ-core-54: the template body is the agent's first
                    // message (matching Herdr's template dispatch); the task
                    // is the second send. An empty body (a template with no
                    // body) delivers the task only, exactly as before.
                    if let body = queue.sync { launchBodies[turn.session] }, !body.isEmpty {
                        let bodyReply = try sessionObject.send(
                            text: body,
                            settleMs: RuneSession.defaultSettleMs,
                            timeoutMs: Self.timeoutMs(for: timeout),
                            waitForRegex: nil,
                            noWait: false,
                            noNewline: false
                        )
                        guard bodyReply.status == .ok else {
                            throw RuneHarnessError.launchFailed(sessionID: turn.session, error: bodyReply.error ?? "the launch body did not settle")
                        }
                    }
                }
                let reply = try sessionObject.send(
                    text: task,
                    settleMs: RuneSession.defaultSettleMs,
                    timeoutMs: Self.timeoutMs(for: timeout),
                    waitForRegex: nil,
                    noWait: false,
                    noNewline: false
                )
                guard reply.status == .ok else {
                    throw RuneHarnessError.launchFailed(sessionID: turn.session, error: reply.error ?? "the launch did not settle")
                }
                let outcome = Self.outcome(from: reply.data ?? [:], session: sessionObject, turn: nil)
                let settled = (reply.data?["settled"] as? Bool) ?? false
                queue.sync {
                    launchTasks[turn.session] = nil
                    launchOutcomes[turn.session] = outcome
                    lastTurnSettledBySession[turn.session] = settled
                }
                saveLaunch(session: turn.session, outcome: outcome, turn: nil)
                return outcome
            }
            return .noTurn
        }
        let recordedTurn: Outcome? = queue.sync { turnOutcomes[turn.session]?[turn.turn!] }
        if let recorded = recordedTurn { return recorded }
        if let stored = storedTurnOutcome(for: turn.session, turn: turn.turn!) { return stored }
        return .unobserved
    }

    // MARK: - ls

    /// The sessions this backend instance has live.
    public func ls() throws -> [SessionRef] {
        queue.sync { () -> [SessionRef] in
            sessions
                .filter { _, session in !session.childFinished }
                .map { (name, _) in SessionRef(address: name, state: "live", name: name, template: nil) }
        }
    }

    // MARK: - kill

    /// Teardown: stop the session's PTY child (the harness seam), then drop the
    /// session from the backend's live set. Idempotent (REQ-core-42): a second
    /// kill on the same session is a no-op success — the first kill reaped the
    /// child through the bounded stop, and a SIGKILL on a reaped pid must not
    /// fail the call.
    public func kill(_ session: SessionID) throws {
        let alreadyStopped: Bool = queue.sync { () -> Bool in
            stoppedSessions.contains(session)
        }
        if alreadyStopped { return }
        let sessionObject = try liveSessionObject(for: session)
        sessionObject.stop()
        queue.sync { () -> Void in
            stoppedSessions.insert(session)
            sessions[session] = nil
            // A reused session id must not inherit the old child's runtime
            // flag: the next launch on this name re-decides it (qwen4 review
            // of the 2026-12-06 bench change).
            agentRuntimeSessions.remove(session)
            // A reused session id must not inherit the old launch's body or
            // task: the next launch on this name re-decides both.
            launchBodies.removeValue(forKey: session)
            launchTasks.removeValue(forKey: session)
        }
    }

    // MARK: - witnessed completion (quest-done-follows-evidence, stage 4b)

    /**
     * The quest-done-follows-evidence seam on the backend that settles turns:
     * after the session turn the conductor asked about has SETTLED — the harness
     * itself observed the child's settle through the ported send-and-settle rules —
     * the harness may mark that work item done WITH the settle evidence attached.
     *
     * The settle row the done carries: the session the settle happened on, when the
     * backend observed the settle, and the settle outcome (the ledger row's `evidence`
     * cites the underlying artifact the award binds to — here the settling session
     * turn).
     *
     * A bare claim — a caller saying done without a harness-witnessed settle — is
     * refused honestly: only a turn whose outcome the backend actually settled `done`
     * yields a completion, and every other answer (`.unobserved`, `.blocked`, the
     * timeout error, the child-exit error) is the refusal, never an invented done.
     */
    public func witnessedCompletion(
        session: SessionID,
        turn: TurnHandle,
        workItem: String,
        timeout: TimeInterval? = nil
    ) throws -> WitnessedCompletion {
        let outcome = try wait(turn, timeout: timeout)
        guard outcome == .done else {
            throw RuneHarnessError.unwitnessedCompletion(workItem: workItem, session: session, turn: turn.turn)
        }
        return WitnessedCompletion(
            session: session,
            turn: turn.turn,
            settledAt: Date(),
            outcome: outcome,
            workItem: workItem
        )
    }

    // MARK: - backend helpers

    /// The bound on waiting for an agent runtime's boot quiet before the
    /// launch task is delivered: past it the task is sent anyway (a runtime
    /// that never prints would otherwise hang the launch forever). The bound
    /// is budgeted against the caller's own wait timeout, never added to it.
    static func bootQuietBoundSeconds(forWaitTimeout timeout: TimeInterval?) -> Double {
        let ceiling = Double(RuneHarness.bootQuietBoundCeilingSeconds)
        guard let timeout, timeout > 0 else { return ceiling }
        return min(ceiling, max(1, timeout / 2))
    }

    static let bootQuietBoundCeilingSeconds: Double = 30

    /// Wait until the runtime's PTY has produced output and stayed quiet one
    /// settle window (the TUI is up and idle), the child exited, or the bound
    /// expired — whichever comes first. The session's PTY is pumped here:
    /// between `start()` and the first send nothing else reads it, so without
    /// pumping, boot output is invisible and the wait can never see quiet.
    static func awaitBootQuiet(_ session: RuneSession, boundSeconds: Double) throws {
        let deadline = Date().addingTimeInterval(boundSeconds)
        while Date() < deadline {
            _ = session.pump()
            if session.childFinished { return }
            if let idle = session.idleMs, session.transcriptBytes > 0, idle >= RuneSession.defaultSettleMs { return }
            Thread.sleep(forTimeInterval: 0.05)
        }
    }

    /// The conductor-side wait bound for one turn, in the backend's settle
    /// timeout units (milliseconds): the requested seconds (the `tob agent …
    /// --timeout` value threaded through `wait`) — the rune backend's own
    /// default (`RuneSession.defaultTimeoutMs`, 120 s) applies ONLY when the
    /// conductor asks for none, otherwise the requested value is passed through
    /// to the backend bound at the requested value, with no upper clamp (the
    /// 120 s is the default, not a ceiling; REQ-core-42).
    static func timeoutMs(for conductorSeconds: TimeInterval?) -> Int {
        let seconds = conductorSeconds ?? (Double(RuneSession.defaultTimeoutMs) / 1000.0)
        let requestedMs = Int((seconds * 1000).rounded())
        return requestedMs
    }

    /// Whether the session's last turn settled — the quest-done-follows-
    /// evidence condition behind a settled answer: the backend observed the
    /// session's latest turn settle (quiet settle / regex match / child exit),
    /// so the transcript the conductor reads carries the settled answer. A
    /// session whose turn never settled keeps answering honestly not-complete
    /// while the child lives.
    private func lastTurnSettled(session: SessionID) -> Bool {
        queue.sync { () -> Bool in
            lastTurnSettledBySession[session] ?? false
        }
    }

    private func liveSessionObject(for session: SessionID) throws -> RuneSession {
        let sessionObject: RuneSession? = queue.sync { sessions[session] }
        guard let sessionObject else {
            throw RuneHarnessError.unknownSession(session)
        }
        return sessionObject
    }

    private func storedLaunchOutcome(for session: SessionID) -> Outcome? {
        guard let store = sessionStore else { return nil }
        do { return try store.load(session: session)?.launchOutcome }
        catch { return nil }
    }

    private func storedTurnOutcome(for session: SessionID, turn: Int) -> Outcome? {
        guard let store = sessionStore else { return nil }
        do { return try store.load(session: session)?.outcome(forTurn: turn) }
        catch { return nil }
    }

    private func saveLaunch(session: String, outcome: Outcome?, turn: Int?) {
        guard let store = sessionStore else { return }
        do { try store.saveLaunch(session: session, outcome: outcome, turn: turn) } catch { }
    }

    private func saveTurn(session: String, turn: Int, outcome: Outcome) {
        guard let store = sessionStore else { return }
        do { try store.saveTurn(session: session, turn: turn, outcome: outcome) } catch { }
    }

    /// The backend's status for one live session: done on a settled exit, working
    /// while the child is within its settle window, idle before the first output.
    private static func status(of session: RuneSession) -> HarnessStatus? {
        if session.childFinished { return (session.exitCode ?? 0) == 0 ? .done : .error }
        if session.childBusy == true { return .working }
        if session.timedOut { return .error }
        return .idle
    }

    /// Map one send-and-settle verdict onto the conductor-facing typed outcome:
    /// a settled turn is done (or an error when the child exited non-zero); an
    /// unsettled turn is the honest timeout error, never a done.
    static func outcome(from data: [String: Any], session: RuneSession, turn: Int?) -> Outcome {
        let turnLabel = turn.map(String.init) ?? "?"
        guard let settled = data["settled"] as? Bool, settled else {
            return .error("timed out waiting for turn \(turnLabel)")
        }
        if data["regex_timed_out"] as? Bool == true { return .error("timed out waiting for turn \(turnLabel) (wait-for-regex)") }
        if data["child_exited"] as? Bool == true {
            if let code = session.exitCode, code != 0 { return .error("turn exited with code \(code)") }
            return .done
        }
        return .done
    }

    /// A task-less launch (`sh -c ""`) exits immediately; a task-bearing launch
    /// is the task text the launch send delivers to the PTY child.
    private static func launchCommand(for task: String) -> [String] {
        task.isEmpty ? ["/bin/sh", "-c", ""] : ["/bin/sh", "-c", task]
    }

    /// A backend-shaped session id for a conductor that named none.
    private static func freshSessionID() -> String {
        let letters = "abcdefghijklmnopqrstuvwxyz0123456789"
        let first = String(letters.randomElement() ?? "a")
        let second = String(letters.randomElement() ?? "a")
        return "rune-\(first)\(second)"
    }
}

// MARK: - errors

/**
 * The `rune` backend's own failures: an unknown session, a launch that did not
 * produce a verdict. Structured enough that a caller branches without matching
 * English prose (design §2.4).
 */
public enum RuneHarnessError: Error, Equatable, CustomStringConvertible {
    case unknownSession(String)
    case launchFailed(sessionID: String, error: String)
    case sendFailed(session: String, error: String)
    case unwitnessedCompletion(workItem: String, session: String, turn: Int?)

    public var description: String {
        switch self {
        case .unknownSession(let session):
            return "harness: rune: unknown session \(session)"
        case .launchFailed(let sessionID, let error):
            return "harness: rune: launch for session \(sessionID) failed: \(error)"
        case .sendFailed(let session, let error):
            return "harness: rune: send on session \(session) did not settle: \(error)"
        case .unwitnessedCompletion(let workItem, let session, let turn):
            return "harness: rune: no witnessed settled turn behind the done claim for work item \(workItem) on session \(session) (turn \(turn.map(String.init) ?? "?"))"
        }
    }
}

// MARK: - witnessed completion

/**
 * The settle evidence a harness-witnessed turn attaches to the work item it
 * marks done (the quest-done-follows-evidence wiring, stage 4b): the session the
 * settle happened on, when the backend observed the settle, and the settle
 * outcome — the settle row the done carries.
 */
public struct WitnessedCompletion: Sendable, Equatable {
    /// The session the settling turn ran on.
    public let session: String
    /// The turn that settled, when the backend numbered turns (`nil` for a task-less launch).
    public let turn: Int?
    /// When the backend observed the turn settle.
    public let settledAt: Date
    /// The settle outcome the backend observed: `.done` for a settled completion.
    public let outcome: Outcome
    /// The work item the done is for.
    public let workItem: String

    public init(session: String, turn: Int?, settledAt: Date, outcome: Outcome, workItem: String) {
        self.session = session
        self.turn = turn
        self.settledAt = settledAt
        self.outcome = outcome
        self.workItem = workItem
    }
}
