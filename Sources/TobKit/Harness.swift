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
    /// the turn. The record lands in the session store (spawn/send write it, a
    /// later invocation reads it back) so a settled turn stays answerable after
    /// the one-shot conductor command that settled it has exited; a turn no
    /// tob process ever waited on is `.unobserved`.
    func send(_ session: SessionID, text: String) throws -> TurnHandle

    /// What did it say / is it done. Carries the structured status *and* the
    /// view the caller asked for (design §2.3). A complete transcript means the
    /// session carries a settled answer the conductor may read the verdict
    /// from: the child exited, the honest timeout fired, or the last turn
    /// settled.
    func read(_ session: SessionID) throws -> Transcript

    /// When has this turn been answered. Returns the recorded outcome for the
    /// turn the backend settled (done / blocked / error / message); when the
    /// settled turn differs from the handle's, the outcome is attributed to the
    /// settled turn, and a later wait re-reads the recorded outcome without
    /// resending. A turn no tob process waited on is `.unobserved`.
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
    /// Remove the terminal right after the program exits (`hc run --rm`,
    /// q-14-2): a herdr-terminal flag for the task family's command runs.
    /// Backends without terminal removal (the daemon-owned rune backend)
    /// refuse it at the command layer; the trait default (false) keeps every
    /// existing launch byte-identical.
    public var rm: Bool

    /// The session tag this spawn carries into the backend's child environment
    /// (`TOB_SESSION_TAG`): the run-scoped identity of the session the spawn
    /// makes. The tag outlives the owning process (it is handed to the backend's
    /// child, which outlives the conductor that spawned it), so a stop step can
    /// assert the run's sessions are gone instead of re-querying a live set the
    /// owning process no longer answers — the rune backend is process-local, so
    /// only a tag can carry the run's identity past the owning process.
    public var sessionTag: String?

    /// The resolved agent runtime argv for a template-backed launch: the
    /// runtime the Herdr template's `command:` line names, tokenized into an
    /// argv (`pi --model omlx/Qwen4-35B-A3B-oQ6e-mtp:high` → `["pi", "--model", ...]`). The
    /// rune backend launches this directly (never through a shell wrapping
    /// prose); a plain command run carries no runtime and no task. Herdr
    /// launches take the task through the template itself, so it ignores the
    /// runtime.
    public var runtime: [String]?

    public init(
        background: Bool = false,
        timeout: TimeInterval? = nil,
        labels: [String: String] = [:],
        template: String? = nil,
        runtime: [String]? = nil,
        sessionTag: String? = nil,
        rm: Bool = false
    ) {
        self.background = background
        self.timeout = timeout
        self.labels = labels
        self.template = template
        self.runtime = runtime
        self.sessionTag = sessionTag
        self.rm = rm
    }
}

/// A harness session as seen by the backend (`ls`): identity + resolved state,
/// plus the backend terminal name and template when `hc ls --json` carries them
/// (they identify which seat a live session belongs to, so a seat-scoped stop
/// never kills an unrelated session).
public struct SessionRef: Sendable, Equatable {
    public let address: String
    public let state: String
    public let name: String?
    public let template: String?

    public init(address: String, state: String, name: String? = nil, template: String? = nil) {
        self.address = address
        self.state = state
        self.name = name
        self.template = template
    }
}

/// The typed outcome of one turn (design §2.1/§2.4): done / blocked / error /
/// message, plus `.no_turn` for turn-less launches and `.unobserved` for turns
/// no tob process ever waited on. Codable: the outcome travels in the durable
/// session record (party-cast-1 build step 2), which a later invocation reads
/// back.
public enum Outcome: Sendable, Equatable, Codable {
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

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        switch kind {
        case "done": self = .done
        case "blocked": self = .blocked
        case "noTurn": self = .noTurn
        case "unobserved": self = .unobserved
        case "error": self = .error(try container.decode(String.self, forKey: .value))
        case "message": self = .message(try container.decode(String.self, forKey: .value))
        default: throw DecodingError.dataCorrupted(DecodingError.Context(
            codingPath: decoder.codingPath,
            debugDescription: "unknown outcome kind \(kind)"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .done:
            try container.encode("done", forKey: .kind)
        case .blocked:
            try container.encode("blocked", forKey: .kind)
        case .noTurn:
            try container.encode("noTurn", forKey: .kind)
        case .unobserved:
            try container.encode("unobserved", forKey: .kind)
        case .error(let reason):
            try container.encode("error", forKey: .kind)
            try container.encode(reason, forKey: .value)
        case .message(let text):
            try container.encode("message", forKey: .kind)
            try container.encode(text, forKey: .value)
        }
    }

    enum CodingKeys: String, CodingKey {
        case kind
        case value
    }
}

/// The conductor-facing transcript view (design §2.3): structured status plus
/// the view the caller asked for.
public struct HarnessTranscript: Sendable, Equatable {
    public let sessionID: String
    public let status: HarnessStatus?
    public let text: String
    /// Whether the session carries a settled answer the conductor's read may
    /// decide from: the child exited, the honest timeout fired, or the last turn
    /// settled (the settled turn is the evidence the session's answer was
    /// observed, quest-done-follows-evidence).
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

/// agent-safety-1 scope 4/5: every live session belonging to a seat, by the
/// tob-owned spawn-time terminal name (`tob-<seat>`) — at the trait level, for
/// conductors generic over the harness trait (F2: one lookup, never a template
/// name, so a hand-launched terminal whose template collides is not adopted).
public func liveSessions<H: Harness>(for seat: SeatsSeat, harness: H) throws -> [String] where H.SessionID == String {
    let spawnName = AgentCommandHarness.spawnName(for: seat)
    return try harness.ls().filter {
        $0.state.lowercased() == "live" && $0.name == spawnName
    }.map { $0.address }
}
