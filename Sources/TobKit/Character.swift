import Foundation

/**
 * Character layer v0 — the pure evidence core behind `tob agent status`.
 *
 * One rule (design §1): every stat is computed from evidence, nothing is
 * hand-set. A missing piece of evidence renders `unknown` (null + empty
 * provenance), never an invented number.
 *
 * v0 computes read-only from existing data only: scorecard rows plus the
 * party line over the quest store, and — since the evidence-ledger first
 * slice — the append-only ledger events that carry the award/evidence the
 * design §6 names. No writes to the character state store, no live harness
 * state. XP is display-only (design §4).
 */

public enum CharacterError: Error, Equatable, CustomStringConvertible {
    case unknownPanel(String)
    case missingScorecard(String)
    case unreadableScorecard(String)
    case missingProfile(String)
    case unreadableProfile(String)
    case profileParse(String)
    case badConfig(key: String, value: String, hint: String)

    public var description: String {
        switch self {
        case .unknownPanel(let name):
            return "unknown character panel: \(name)"
        case .missingScorecard(let path):
            return "scorecard not found: \(path) (pass --scorecard <path>)"
        case .unreadableScorecard(let path):
            return "scorecard unreadable: \(path) (check the file is JSONL, or pass --scorecard <path>)"
        case .missingProfile(let path):
            return "profile not found: \(path) (pass --profile <path>)"
        case .unreadableProfile(let path):
            return "profile unreadable: \(path) (check the file is UTF-8 text)"
        case .profileParse(let detail):
            return "profile parse error: \(detail)"
        case .badConfig(let key, let value, let hint):
            return "invalid character_config \(key): \(value) (\(hint))"
        }
    }
}

// MARK: - Sources

/// Where a character's computed numbers came from: the scorecard path they
/// were recomputed from and how many rows that file held, plus the evidence
/// ledger they came from (design §6) when the ledger carried rows.
public struct CharacterSource: Sendable, Equatable, Codable {
    public let scorecardPath: String
    public let rowCount: Int
    public let ledgerPath: String?
    public let ledgerRowCount: Int?
    /// F5 (agent-safety-2): whether the panel's ledger read passed the same
    /// hash-chain verify `tob ledger verify` runs; absent in stored blocks
    /// written before the marker existed, and false when the ledger did not
    /// verify (the honest unverified wording renders next to the panel).
    public let ledgerVerified: Bool?

    public init(scorecardPath: String, rowCount: Int, ledgerPath: String? = nil, ledgerRowCount: Int? = nil, ledgerVerified: Bool? = nil) {
        self.scorecardPath = scorecardPath
        self.rowCount = rowCount
        self.ledgerPath = ledgerPath
        self.ledgerRowCount = ledgerRowCount
        self.ledgerVerified = ledgerVerified
    }

    private enum CodingKeys: String, CodingKey {
        case scorecardPath, rowCount, ledgerPath, ledgerRowCount, ledgerVerified
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        scorecardPath = try c.decode(String.self, forKey: .scorecardPath)
        rowCount = try c.decode(Int.self, forKey: .rowCount)
        ledgerPath = try c.decodeIfPresent(String.self, forKey: .ledgerPath)
        ledgerRowCount = try c.decodeIfPresent(Int.self, forKey: .ledgerRowCount)
        ledgerVerified = try c.decodeIfPresent(Bool.self, forKey: .ledgerVerified)
    }
}

// MARK: - Skills and stats

/// One skill's computed level (0–5), its windowed evidence mean, the number of
/// scored rows behind it, and whether the <3-row cap annotated it.
public struct CharacterSkill: Sendable, Equatable, Codable {
    public let name: String
    public let level: Int
    public let mean: Double?
    public let rowCount: Int
    public let capped: Bool

    public init(name: String, level: Int, mean: Double?, rowCount: Int, capped: Bool) {
        self.name = name
        self.level = level
        self.mean = mean
        self.rowCount = rowCount
        self.capped = capped
    }

    /// The `capped, n=<rows>` annotation for a capped skill, nil when not capped.
    public var capAnnotation: String? {
        guard capped, rowCount > 0 else { return nil }
        return "capped, n=\(rowCount)"
    }
}

/// One stat's computed value and the provenance of that value. A nil value is
/// `unknown` (design §1) and carries an empty provenance list.
public struct CharacterStat: Sendable, Equatable, Codable {
    public let name: String
    public let value: Double?
    public let provenance: [String]

    public init(name: String, value: Double?, provenance: [String]) {
        self.name = name
        self.value = value
        self.provenance = provenance
    }
}

// MARK: - Character configuration (depth: design §11.1/§11.2)

/// The level-curve and XP-economy configuration of a character (design
/// §11.1/§11.2). 1.0 accepts only the `sqrt` curve (the approved §4 formula);
/// `base` is a positive integer that drives both the level and the xp-to-next
/// threshold. The v0 numbers are the defaults, so a profile without a
/// `character_config:` block computes exactly what v0 computed.
public struct CharacterConfig: Sendable, Equatable, Codable {
    public let curve: String
    public let base: Int
    public let completionAward: Int
    public let reviewVerdictAward: Int
    public let completionMinChough: Int

    /// The v1 defaults (Leif's XP change, 2026-12-10): the classic curve as
    /// the default, base 100, 40 completion, 15 review verdict, completion
    /// threshold 50. Valid by construction (the literals satisfy every
    /// check); a throw here would be a build-time-constant bug.
    public static var `default`: CharacterConfig {
        try! CharacterConfig(
            curve: "classic", base: 100,
            completionAward: 40, reviewVerdictAward: 15,
            completionMinChough: 50)
    }

    /// The validating init: a bad value is a plain `CharacterError.badConfig`
    /// naming the key and the value, never a silent fallback.
    public init(
        curve: String = CharacterConfig.default.curve,
        base: Int = CharacterConfig.default.base,
        completionAward: Int = CharacterConfig.default.completionAward,
        reviewVerdictAward: Int = CharacterConfig.default.reviewVerdictAward,
        completionMinChough: Int = CharacterConfig.default.completionMinChough
    ) throws {
        guard curve == "sqrt" || curve == "classic" else {
            throw CharacterError.badConfig(key: "level_curve.curve", value: curve, hint: "accepts \"sqrt\" or \"classic\" (the default)")
        }
        guard base > 0 else {
            throw CharacterError.badConfig(key: "level_curve.base", value: "\(base)", hint: "must be a positive integer")
        }
        guard completionAward >= 0 else {
            throw CharacterError.badConfig(key: "xp_awards.completion", value: "\(completionAward)", hint: "must be ≥ 0")
        }
        guard reviewVerdictAward >= 0 else {
            throw CharacterError.badConfig(key: "xp_awards.review_verdict", value: "\(reviewVerdictAward)", hint: "must be ≥ 0")
        }
        guard (0...100).contains(completionMinChough) else {
            throw CharacterError.badConfig(key: "xp_awards.completion_min_chough", value: "\(completionMinChough)", hint: "must be 0–100")
        }
        self.curve = curve
        self.base = base
        self.completionAward = completionAward
        self.reviewVerdictAward = reviewVerdictAward
        self.completionMinChough = completionMinChough
    }

    /// Decoding routes through the validating init: a decoded config can
    /// never carry a bad value (synthesized decoding would bypass the
    /// guards). Missing keys fall back to the v0 defaults.
    public init(from decoder: Decoder) throws {
        struct Flat: Decodable {
            let curve: String?
            let base: Int?
            let completionAward: Int?
            let reviewVerdictAward: Int?
            let completionMinChough: Int?
        }
        let flat = try Flat(from: decoder)
        try self.init(
            curve: flat.curve ?? CharacterConfig.default.curve,
            base: flat.base ?? CharacterConfig.default.base,
            completionAward: flat.completionAward ?? CharacterConfig.default.completionAward,
            reviewVerdictAward: flat.reviewVerdictAward ?? CharacterConfig.default.reviewVerdictAward,
            completionMinChough: flat.completionMinChough ?? CharacterConfig.default.completionMinChough
        )
    }
}

// MARK: - Character state

/// The computed character block for one character (design §3/§5): level, xp,
/// xp_next, skills, stats, tasks_completed, sources and the computed timestamp.
public struct CharacterState: Sendable, Equatable {
    public let name: String
    public let level: Int
    public let xp: Int
    public let xpNext: Int
    public let skills: [CharacterSkill]
    public let stats: [CharacterStat]
    public let tasksCompleted: Int
    public let tasksCompletedProvenance: [String]
    public let sources: CharacterSource
    public let computedAt: String?
    /// The four XP source bars (Leif's XP change, REQ-core-38): requests,
    /// tokens-per-second, confidence and tob-use, each with the provenance
    /// naming where its number came from. Empty before the panel fills them.
    public let xpSources: [XpSourceBar]

    public init(
        name: String,
        level: Int,
        xp: Int,
        xpNext: Int,
        skills: [CharacterSkill],
        stats: [CharacterStat],
        tasksCompleted: Int,
        tasksCompletedProvenance: [String] = [],
        sources: CharacterSource,
        computedAt: String? = nil,
        xpSources: [XpSourceBar] = []
    ) {
        self.name = name
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.skills = skills
        self.stats = stats
        self.tasksCompleted = tasksCompleted
        self.tasksCompletedProvenance = tasksCompletedProvenance
        self.sources = sources
        self.computedAt = computedAt
        self.xpSources = xpSources
    }
}

// MARK: - JSON shape for `tob agent status --json`

/// The `--json` payload: one sorted-key JSON object with the per-character
/// blocks: name, model id, level, xp, xp_next, skills with row counts, stats,
/// provenance, party, sources (paths + row counts) and the computed timestamp.
public struct CharacterPanelJSON: Sendable, Equatable, Codable {
    public let characters: [CharacterPanelJSONEntry]
    public let dps: PartyDps?
    /// The unified party table (REQ-core-54): one row per live seat across
    /// both backends (name, backend, state, tok/s); nil when the roster view
    /// does not render it (a single-panel view) or no backend answered.
    public let partySeats: [PartySeat]?

    public init(characters: [CharacterPanelJSONEntry], dps: PartyDps? = nil, partySeats: [PartySeat]? = nil) {
        self.characters = characters
        self.dps = dps
        self.partySeats = partySeats
    }
}

public struct CharacterPanelJSONEntry: Sendable, Equatable, Codable {
    public let name: String
    public let modelId: String
    public let level: Int
    public let xp: Int
    public let xpNext: Int
    public let skills: [CharacterSkill]
    public let stats: [CharacterStat]
    public let tasksCompleted: Int
    public let tasksCompletedProvenance: [String]
    public let party: String
    public let sources: CharacterSource
    public let computedAt: String?
    /// The four XP source bars with provenance (Leif's XP change, REQ-core-38).
    public let xpSources: [XpSourceBar]

    public init(
        name: String,
        modelId: String,
        level: Int,
        xp: Int,
        xpNext: Int,
        skills: [CharacterSkill],
        stats: [CharacterStat],
        tasksCompleted: Int,
        tasksCompletedProvenance: [String],
        party: String,
        sources: CharacterSource,
        computedAt: String? = nil,
        xpSources: [XpSourceBar] = []
    ) {
        self.name = name
        self.modelId = modelId
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.skills = skills
        self.stats = stats
        self.tasksCompleted = tasksCompleted
        self.tasksCompletedProvenance = tasksCompletedProvenance
        self.party = party
        self.sources = sources
        self.computedAt = computedAt
        self.xpSources = xpSources
    }
}

/// The stored (cached) computed character block: the drift/staleness input of
/// design §6. Read-only in v0 — the writer (`tob agent update`) is a later slice.
public struct CharacterStoredBlock: Sendable, Equatable, Codable {
    public let computed: String?
    public let level: Int?
    public let xp: Int?
    public let xpNext: Int?
    public let skills: [CharacterSkill]?
    public let stats: [CharacterStat]?
    public let tasksCompleted: Int?
    public let tasksCompletedProvenance: [String]?

    public init(
        computed: String? = nil,
        level: Int? = nil,
        xp: Int? = nil,
        xpNext: Int? = nil,
        skills: [CharacterSkill]? = nil,
        stats: [CharacterStat]? = nil,
        tasksCompleted: Int? = nil,
        tasksCompletedProvenance: [String]? = nil
    ) {
        self.computed = computed
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.skills = skills
        self.stats = stats
        self.tasksCompleted = tasksCompleted
        self.tasksCompletedProvenance = tasksCompletedProvenance
    }

    /// Whether the stored block differs from a freshly computed one.
    public func differsFrom(_ state: CharacterState) -> Bool {
        if level != state.level || xp != state.xp || xpNext != state.xpNext { return true }
        if tasksCompleted != state.tasksCompleted { return true }
        if let storedSkills = skills, storedSkills != state.skills { return true }
        if let storedStats = stats, storedStats != state.stats { return true }
        if let storedProvenance = tasksCompletedProvenance, storedProvenance != state.tasksCompletedProvenance { return true }
        return false
    }
}

// MARK: - Characters

/// One seated character: the agent identity the panel renders.
public struct Character: Sendable, Equatable, Codable {
    public let id: String
    public let displayName: String
    public let glyph: String?
    public let modelId: String
    public let seat: String?

    public init(id: String, displayName: String, glyph: String?, modelId: String, seat: String? = nil) {
        self.id = id
        self.displayName = displayName
        self.glyph = glyph
        self.modelId = modelId
        self.seat = seat
    }
}

public extension CharacterError {
    /// The panels that are known on this machine: the configured roster's
    /// character ids, sorted — derived, never a hand-list that drifts (F13).
    static func knownPanels(in roster: [Character]) -> [String] {
        roster.map { $0.id }.sorted()
    }
}
