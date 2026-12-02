import Foundation

/// Shared agent-driving helpers: the backend is picked from the seat's
/// `harness` field (an unimplemented backend refuses — no silent Herdr
/// default), the seat's live session is found by the backend terminal's name
/// (the spawn-time name is the seat's template or seat name), and the wait
/// default is one place.
public enum AgentCommandHarness {
    public static let defaultWaitSeconds: Double = 600

    public static func waitSeconds(_ override: Double?) -> TimeInterval {
        guard let override, override > 0 else { return defaultWaitSeconds }
        return override
    }

    /// The harness trait for a seat's configured backend. Only the Herdr backend
    /// is implemented; anything else refuses with the seat and the value named.
    public static func makeHarness(for seat: SeatsSeat, kit: TobKit, environment: [String: String]) throws -> HerdrHarness {
        guard seat.harness == "herdr" else {
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
        return HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: environment)
    }

    /// Backend selection (rune port stage 4): the `rune` backend for a seat whose
    /// harness binding names one (`rune`, `rune-shell`) — the Swift port's local
    /// PTY child facade (`RuneHarness`). The herdr backend answers `herdr` seats
    /// through `makeHarness` above; a rune seat is answered here, and a seat bound
    /// to any other harness still refuses.
    public static func makeRuneHarness(for seat: SeatsSeat) throws -> RuneHarness {
        guard ["rune", "rune-shell"].contains(seat.harness) else {
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
        return RuneHarness()
    }

    /// The seat's live session, if any: `hc ls --json` terminals carry the
    /// spawn-time name; a seat's sessions are the live ones whose name matches
    /// the seat's spawn name (template when set, else the seat name).
    public static func liveSession(for seat: SeatsSeat, harness: HerdrHarness) throws -> String? {
        try liveSessions(for: seat, harness: harness).first
    }

    /// The tob-owned spawn-time terminal name for a seat: namespaced so two
    /// seats sharing a template (and any hand-launched `hc run --name
    /// <template>` terminal) are distinct sessions (corvid-agent #58 finding 2).
    public static func spawnName(for seat: SeatsSeat) -> String {
        return "tob-\(seat.name)"
    }

    /// Every live session belonging to the seat, by the tob-owned spawn name.
    public static func liveSessions(for seat: SeatsSeat, harness: HerdrHarness) throws -> [String] {
        let spawnName = spawnName(for: seat)
        return try harness.ls().filter {
            $0.state.lowercased() == "live" && $0.name == spawnName
        }.map { $0.address }
    }
}

public enum AgentDrivingError: Error, CustomStringConvertible {
    case unimplementedHarness(seat: String, harness: String)
    case unknownSeat(name: String, seatsFile: String)

    public var description: String {
        switch self {
        case .unimplementedHarness(let seat, let harness):
            return "agent: seat \(seat) names harness \(harness), which tob does not implement yet (only herdr) — no session was touched"
        case .unknownSeat(let name, let seatsFile):
            return "agent: unknown agent: \(name) (no seat named \(name) in the seats config — the roster is the one seats file \(seatsFile), overridable with TOB_SEATS)"
        }
    }
}
extension AgentCommandHarness {
    /// Resolve a character/agent name onto its configured seat through the one
    /// seats config roster. A name that is not a configured seat refuses plainly
    /// — there is no built-in character fallback (agent-safety-1 scope 2 roster
    /// de-hardcoding; TOB-6).
    public static func seat(forName name: String) throws -> SeatsSeat {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        guard let seat = seats.first(where: { $0.name == name }) else {
            throw AgentDrivingError.unknownSeat(name: name, seatsFile: SeatsConfig.configHome(in: env).appendingPathComponent("tob.toml", isDirectory: false).path)
        }
        return seat
    }

}
