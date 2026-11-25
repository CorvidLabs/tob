import Foundation

/**
 * The conductor-facing harness trait — `docs/DESIGN-harness-layer.md`, the
 * approved design for tob issue #35 (quest q-13 / subquest q-13-1, design gate
 * PR #36, Leif 'I approve', design fix round applied 2026-11-24).
 *
 * Exactly six operations, nothing more. `status` is deliberately *not* a
 * separate trait method: it is the terminal state of a `read` on a live session
 * and of the outcome of a `wait` on a turn. Folding it in keeps the surface at
 * six operations — spawn, send, read, wait, ls, kill — which is what a conductor
 * actually drives (REQ-core-24).
 */
public protocol Harness: Sendable {
    associatedtype SessionID: Sendable & Equatable
    associatedtype TurnHandle: Sendable & Equatable
    associatedtype Transcript: Sendable

    associatedtype SpawnOptions: Sendable

    /// Give me a place that will run `task` in `cwd`, plus the handle for that
    /// launch turn. Template-run backends get the launch handle from the
    /// backend's own result (`hc run --json` → `first_message.turn`); backends
    /// whose launch has no turn (a plain command run) return a launch handle
    /// carrying the typed outcome `.no_turn`.
    func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle)

    /// Submit input and give me its outcome handle. Retrying `wait` on the
    /// handle never resends input; the backend records the observed outcome for
    /// the turn. This slice keeps outcomes in process memory (lost when the tob
    /// process exits); cross-process persistence is 1.0 work.
    func send(_ session: SessionID, text: String) throws -> TurnHandle

    /// What did it say / is it done. Carries the structured status *and* the
    /// view the caller asked for (design §2.3).
    func read(_ session: SessionID) throws -> Transcript

    /// When has this turn been answered. Returns the recorded outcome for the
    /// turn the backend settled (done / blocked / error / message); when the
    /// settled turn differs from the handle's, the outcome is attributed to the
    /// settled turn, and a later wait re-observes without resending. A turn no
    /// tob process waited on is `.unobserved`.
    func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome

    /// What is alive / what exists.
    func ls() throws -> [SessionRef]

    /// Teardown. Idempotent; the backend decides between graceful and force paths.
    func kill(_ session: SessionID) throws
}

/// Options for one spawn (design: `spawn(name, task, cwd, options)`).
public struct HarnessSpawnOptions: Sendable, Equatable {
    /// Start the terminal detached and come back at once (`hc run --bg`).
    public var background: Bool
    /// Bound on the conductor-side wait after the spawn.
    public var timeout: TimeInterval?
    public var labels: [String: String]
    /// Herdr template for a template launch; nil for a plain command run.
    public var template: String?

    public init(
        background: Bool = false,
        timeout: TimeInterval? = nil,
        labels: [String: String] = [:],
        template: String? = nil
    ) {
        self.background = background
        self.timeout = timeout
        self.labels = labels
        self.template = template
    }
}

/// A harness session as seen by the backend (`ls`): identity + resolved state.
public struct SessionRef: Sendable, Equatable {
    public let address: String
    public let state: String

    public init(address: String, state: String) {
        self.address = address
        self.state = state
    }
}

/// The typed outcome of one turn (design §2.1/§2.4): done / blocked / error /
/// message, plus `.no_turn` for turn-less launches and `.unobserved` for turns
/// no tob process ever waited on.
public enum Outcome: Sendable, Equatable {
    /// The turn ran to a settled done.
    case done
    /// A person is needed (permission or question).
    case blocked
    /// The turn failed; carries the reason.
    case error(String)
    /// The turn ended by delivering a message rather than a terminal status.
    case message(String)
    /// The launch had no turn to wait on (a plain command run).
    case noTurn
    /// No tob process ever waited on this turn.
    case unobserved
}

/// The conductor-facing transcript view (design §2.3): structured status plus
/// the view the caller asked for.
public struct HarnessTranscript: Sendable, Equatable {
    public let sessionID: String
    public let status: HarnessStatus?
    public let text: String
    public let complete: Bool
    public let how: String
    public let why: String?

    public init(
        sessionID: String,
        status: HarnessStatus?,
        text: String,
        complete: Bool,
        how: String,
        why: String? = nil
    ) {
        self.sessionID = sessionID
        self.status = status
        self.text = text
        self.complete = complete
        self.how = how
        self.why = why
    }
}

/// The agent-status words a backend may report (design §2.4 / `hc schema`).
public enum HarnessStatus: String, Sendable, Equatable, CaseIterable {
    case idle = "idle"
    case working = "working"
    case done = "done"
    case blocked = "blocked"
    case error = "error"
}

/// The durable turn handle: which session it belongs to and which turn it is;
/// a nil turn marks a turn-less launch handle.
public struct HarnessTurn: Sendable, Equatable {
    public let session: String
    public let turn: Int?

    public init(session: String, turn: Int?) {
        self.session = session
        self.turn = turn
    }
}
