import Foundation

/**
 * The control plane's live-agent view (control-plane FRD FR-1, quest q-12):
 * which agents are working right now, from two independent sources —
 * daemon-owned rune sessions (the daemon seam's `status` op) and herdr
 * terminals (`hc ls --json` through the HerdrHarness). Each source degrades
 * independently and honestly: a source that cannot be asked is reported as
 * unavailable with its reason, never silently dropped, never a hang.
 *
 * The concurrency cap lives in the seats file's `[agents] max_live` (FR-2):
 * unset or absent means no cap — the current behavior. An unparseable value
 * is refused with a plain error, never guessed.
 */

public struct AgentsLiveSource: Sendable, Equatable {
    public var available: Bool
    public var reason: String?
    public var agents: [AgentsLiveAgent]

    public init(available: Bool, reason: String? = nil, agents: [AgentsLiveAgent] = []) {
        self.available = available
        self.reason = reason
        self.agents = agents
    }
}

public struct AgentsLiveAgent: Sendable, Equatable {
    public var name: String
    public var state: String
    public var source: String
    /// The backend's session address when the source carries one (q-14-2):
    /// herdr terminals do — the target the observation verbs and JSON
    /// consumers aim at; daemon-rune statuses name the session, they do not
    /// address it (nil).
    public var address: String?
    /// Whether the row is a FINISHED terminal (q-14-2: only the herdr source
    /// under `--all` carries finished rows). Finished rows never count against
    /// the live cap.
    public var finished: Bool

    public init(name: String, state: String, source: String, address: String? = nil, finished: Bool = false) {
        self.name = name
        self.state = state
        self.source = source
        self.address = address
        self.finished = finished
    }
}

public struct AgentsLive: Sendable, Equatable {
    public var rune: AgentsLiveSource
    public var herdr: AgentsLiveSource

    /// The total LIVE count across the sources that answered: finished rows
    /// (q-14-2, herdr `--all`) never count against the cap.
    public var count: Int {
        rune.agents.filter { !$0.finished }.count + herdr.agents.filter { !$0.finished }.count
    }

    public init(rune: AgentsLiveSource, herdr: AgentsLiveSource) {
        self.rune = rune
        self.herdr = herdr
    }

    // MARK: the cap

    /// The `[agents] max_live` cap from the seats file: nil means no cap.
    /// An unparseable value is a plain error naming the file and the line's
    /// meaning — never a guessed limit.
    public static func maxLive(tables: [String: [String: String]]) throws -> Int? {
        guard let raw = tables["agents"]?["max_live"], !raw.isEmpty else { return nil }
        guard let value = Int(raw), value >= 0 else {
            throw SeatsError.invalidAgentsCap(raw)
        }
        return value
    }

    /// The headroom under the cap: nil cap = nil headroom (unbounded).
    public func headroom(cap: Int?) -> Int? {
        cap.map { max(0, $0 - count) }
    }

    /// Whether the live count is KNOWN: a cap can only be enforced against a
    /// count that both sources answered (corvid-agent, PR #122 — the cap must
    /// fail closed, or a down `hc`/daemon silently zeroes the count and the
    /// cap never fires).
    public var countKnown: Bool { rune.available && herdr.available }

    /// The refusal the harness run gives when the cap is set but the count is
    /// unknown (FR-2, fail closed): plain, naming the cap and each
    /// unavailable source's reason.
    public static func capUnknownRefusal(cap: Int, live: AgentsLive) -> String {
        var reasons: [String] = []
        if !live.rune.available { reasons.append("daemon-rune: \(live.rune.reason ?? "unavailable")") }
        if !live.herdr.available { reasons.append("herdr: \(live.herdr.reason ?? "unavailable")") }
        return "[agents] max_live is \(cap) but the live count is unknown (\(reasons.joined(separator: "; "))) — fix the source or remove the cap"
    }

    /// The refusal the harness run gives at the cap (FR-2): plain, naming the
    /// cap, the live count, and the live holders.
    public static func capRefusal(cap: Int, live: AgentsLive) -> String {
        let holders = (live.rune.agents + live.herdr.agents).map { "\($0.name) (\($0.source))" }.joined(separator: ", ")
        return "live-agent cap reached: \(live.count) of \(cap) agents are live (\(holders)) — stop one or raise [agents] max_live in the tob config"
    }
}

// MARK: gathering (real paths)

extension AgentsLive {
    /// Gather the live view from both sources (FR-1). Each source degrades
    /// independently: an absent daemon is a plain unavailable note; a missing
    /// or failing `hc` is the same. Neither failure stops the other source.
    ///
    /// `all` (q-14-2, `tob agents --all`) adds the herdr source's FINISHED
    /// terminals (marked `finished`, never counted against the cap); the
    /// daemon-rune source answers live sessions only either way.
    public static func gather(
        daemonSocket: URL,
        hcPath: String = "hc",
        environment: [String: String] = ProcessInfo.processInfo.environment,
        all: Bool = false
    ) -> AgentsLive {
        let rune: AgentsLiveSource
        if !DaemonRuneTransport.isAvailable(socketURL: daemonSocket) {
            rune = AgentsLiveSource(available: false, reason: "the tob daemon is not serving \(daemonSocket.path) (rune sessions are daemon-owned; start it with: tob daemon run)")
        } else {
            do {
                let response = try DaemonRuneTransport.send(DaemonRuneRequest(op: "status"), to: daemonSocket, readTimeout: 10)
                rune = AgentsLiveSource(
                    available: true,
                    agents: (response.statuses ?? []).map {
                        AgentsLiveAgent(name: $0.name, state: $0.state, source: "daemon-rune")
                    }
                )
            } catch {
                rune = AgentsLiveSource(available: false, reason: DaemonCore.plain(error))
            }
        }
        let herdr: AgentsLiveSource
        do {
            let harness = HerdrHarness(client: HcClient(executable: hcPath), environment: environment)
            let refs = all ? try harness.lsAll() : try harness.ls()
            herdr = AgentsLiveSource(
                available: true,
                agents: refs.map { ref in
                    AgentsLiveAgent(
                        name: ref.name ?? ref.address,
                        state: ref.state,
                        source: "herdr",
                        address: ref.address,
                        finished: ref.state.lowercased() == "finished"
                    )
                }
            )
        } catch {
            herdr = AgentsLiveSource(available: false, reason: DaemonCore.plain(error))
        }
        return AgentsLive(rune: rune, herdr: herdr)
    }

    /// The board report `tob agents` prints (REQ-core-board-4): one row per
    /// live agent — the shared BoardStatus glyph beside `name — state
    /// (source)`, the state word mapped onto the shared vocabulary through
    /// `BoardStatus.agentState` — then each unavailable source's reason, then
    /// the cap line. The reason and cap lines are byte-identical to the plain
    /// report; only the state vocabulary is new. Color tints each row's label
    /// and only when asked. Pure: the same live view and color request always
    /// render to the same bytes.
    public func report(cap: Int?, color: Bool) -> String {
        var rows: [BoardRow] = []
        for agent in rune.agents {
            rows.append(BoardRow(label: "\(agent.name) — \(agent.state) (daemon-rune)", status: .agentState(agent.state)))
        }
        for agent in herdr.agents {
            rows.append(BoardRow(label: "\(agent.name) — \(agent.state) (herdr)", status: .agentState(agent.state)))
        }
        var lines: [String] = []
        let board = BoardRenderer.render(rows: rows, color: color)
        if !board.isEmpty { lines.append(board) }
        if let reason = rune.reason { lines.append("· daemon-rune: \(reason)") }
        if let reason = herdr.reason { lines.append("· herdr: \(reason)") }
        if let cap {
            lines.append("cap \(cap), live \(count), headroom \(headroom(cap: cap) ?? 0)")
        } else {
            lines.append("no cap set ([agents] max_live in the tob config), live \(count)")
        }
        return lines.joined(separator: "\n")
    }

    /// The pure JSON view behind `tob agents --json` (q-14-2): the cap view
    /// plus every row the gather answered with — each herdr row carrying its
    /// session address, finished rows only under `--all` — and each
    /// unavailable source's honest reason. Snake-case keys, the shape agents
    /// consume the hc payloads under.
    public func json(cap: Int?) -> AgentsLiveJSON {
        var rows: [AgentsLiveAgentJSON] = []
        for agent in rune.agents {
            rows.append(AgentsLiveAgentJSON(name: agent.name, state: agent.state, source: agent.source, address: agent.address, finished: agent.finished))
        }
        for agent in herdr.agents {
            rows.append(AgentsLiveAgentJSON(name: agent.name, state: agent.state, source: agent.source, address: agent.address, finished: agent.finished))
        }
        var unavailable: [String: String] = [:]
        if !rune.available { unavailable["daemon-rune"] = rune.reason ?? "unavailable" }
        if !herdr.available { unavailable["herdr"] = herdr.reason ?? "unavailable" }
        return AgentsLiveJSON(
            cap: cap,
            live: count,
            headroom: headroom(cap: cap),
            countKnown: countKnown,
            agents: rows,
            unavailable: unavailable
        )
    }
}

/// One agent row in the `tob agents --json` surface (q-14-2).
public struct AgentsLiveAgentJSON: Sendable, Equatable, Codable {
    public var name: String
    public var state: String
    public var source: String
    public var address: String?
    public var finished: Bool

    public init(name: String, state: String, source: String, address: String? = nil, finished: Bool = false) {
        self.name = name
        self.state = state
        self.source = source
        self.address = address
        self.finished = finished
    }
}

/// The `tob agents --json` document (q-14-2): the cap view, every answered
/// row with its address, and each unavailable source's reason.
public struct AgentsLiveJSON: Sendable, Equatable, Codable {
    public var cap: Int?
    public var live: Int
    public var headroom: Int?
    public var countKnown: Bool
    public var agents: [AgentsLiveAgentJSON]
    public var unavailable: [String: String]

    public init(cap: Int?, live: Int, headroom: Int?, countKnown: Bool, agents: [AgentsLiveAgentJSON], unavailable: [String: String]) {
        self.cap = cap
        self.live = live
        self.headroom = headroom
        self.countKnown = countKnown
        self.agents = agents
        self.unavailable = unavailable
    }

    enum CodingKeys: String, CodingKey {
        case cap
        case live
        case headroom
        case countKnown = "count_known"
        case agents
        case unavailable
    }
}
