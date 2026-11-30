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

    /// The panels that are known on this machine: the configured roster's
    /// character ids (agent-safety-1 scope 2: the roster is config-only, never a
    /// built-in example list).
    public static func knownPanels(in roster: [Character]) -> [String] {
        roster.map { $0.id }.sorted()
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

    /// The v0 defaults: sqrt curve, base 100, 40 completion, 15 review verdict,
    /// completion threshold 50. Valid by construction (the literals satisfy
    /// every check); a throw here would be a build-time-constant bug.
    public static var `default`: CharacterConfig {
        try! CharacterConfig(
            curve: "sqrt", base: 100,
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
        guard curve == "sqrt" else {
            throw CharacterError.badConfig(key: "level_curve.curve", value: curve, hint: "1.0 accepts only \"sqrt\"")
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
        computedAt: String? = nil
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
    }
}

// MARK: - JSON shape for `tob agent status --json`

/// The `--json` payload: one sorted-key JSON object with the per-character
/// blocks: name, model id, level, xp, xp_next, skills with row counts, stats,
/// provenance, party, sources (paths + row counts) and the computed timestamp.
public struct CharacterPanelJSON: Sendable, Equatable, Codable {
    public let characters: [CharacterPanelJSONEntry]
    public let dps: PartyDps?

    public init(characters: [CharacterPanelJSONEntry], dps: PartyDps? = nil) {
        self.characters = characters
        self.dps = dps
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
        computedAt: String? = nil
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

// MARK: - Math

/// The pure XP / level / skill-band rules of design §4.
public enum CharacterMath: Sendable {
    /// `floor(sqrt(max(0, xp) / base))` — the level formula with a
    /// configurable base (design §11.2), with the `max(0, …)` clamp that
    /// keeps a negative XP total from producing a NaN level. An
    /// out-of-contract base (≤ 0, which `CharacterConfig` refuses) is
    /// total, not a trap: it computes level 0.
    public static func level(forXp xp: Int, base: Int) -> Int {
        guard base > 0 else { return 0 }
        let value = (Double(max(0, xp)) / Double(base)).squareRoot()
        return Int(value.rounded(.down))
    }

    /// v0: the base-100 curve.
    public static func level(forXp xp: Int) -> Int {
        level(forXp: xp, base: 100)
    }

    /// The next level's xp threshold: `base * (level + 1)²` (design §11.2).
    /// Total on out-of-contract input: base ≤ 0 gives 0, and a threshold
    /// above `Int.max` clamps to `Int.max` instead of trapping in `Int(…)`.
    public static func xpNext(forLevel level: Int, base: Int) -> Int {
        guard base > 0 else { return 0 }
        let next = Double(level) + 1
        let threshold = next * next * Double(base)
        if threshold > Double(Int.max) { return Int.max }
        return Int(threshold)
    }

    /// v0: the base-100 curve.
    public static func xpNext(forLevel level: Int) -> Int {
        xpNext(forLevel: level, base: 100)
    }

    /// The skill band for a windowed evidence mean (0–100 scale): 0 = no rows,
    /// 1 = <50, 2 = 50–64, 3 = 65–74, 4 = 75–89, 5 = ≥90.
    public static func band(forMean mean: Double?) -> Int {
        guard let mean else { return 0 }
        if mean < 50 { return 1 }
        if mean < 65 { return 2 }
        if mean < 75 { return 3 }
        if mean < 90 { return 4 }
        return 5
    }

    /// The skill level: the band, capped at level 2 when fewer than 3 scored
    /// rows exist (design §4, Fable delta residual F9). The cap is a ceiling,
    /// never a floor: a low mean keeps its own lower band.
    public static func skillLevel(mean: Double?, rowCount: Int) -> Int {
        if rowCount == 0 { return 0 }
        let band = band(forMean: mean)
        if rowCount < 3 { return min(2, band) }
        return band
    }

    /// The ISO-8601 UTC timestamp of a computation.
    public static func iso8601(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: date)
    }

    /// The mean of the non-null values of a list of optional doubles; nil when
    /// no value is present.
    public static func mean(_ values: [Double?]) -> Double? {
        let present = values.compactMap { $0 }
        guard !present.isEmpty else { return nil }
        return present.reduce(0, +) / Double(present.count)
    }

    /// Round a mean to `places` decimals (the display/stat precision).
    public static func rounded(_ value: Double, to places: Int) -> Double {
        let factor = pow(10, Double(places))
        return Double(round(value * factor)) / factor
    }

    /// The ISO-8601 UTC date of an ISO-8601 timestamp string.
    public static func date(fromISO iso: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.date(from: iso)
    }

    /// The newest evidence date of a scorecard row set (the `ts` field, `yyyy-MM-dd HH:mm`).
    public static func newestEvidenceDate(_ rows: [ScorecardRow]) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        var newest: Date?
        for row in rows {
            if let ts = row.ts, let date = formatter.date(from: ts) {
                if newest == nil || date > newest! { newest = date }
            }
        }
        return newest
    }
}

// MARK: - Scorecard

/// The `confidence` block of a scorecard row.
public struct ScorecardConfidence: Sendable, Equatable, Codable {
    public let toolCalls: Int?
    public let reviewAccuracy: Int?
    public let gatesSafety: Int?

    public init(toolCalls: Int? = nil, reviewAccuracy: Int? = nil, gatesSafety: Int? = nil) {
        self.toolCalls = toolCalls
        self.reviewAccuracy = reviewAccuracy
        self.gatesSafety = gatesSafety
    }

    public enum CodingKeys: String, CodingKey {
        case toolCalls = "tool_calls"
        case reviewAccuracy = "review_accuracy"
        case gatesSafety = "gates_safety"
    }
}

/// The `scores` block of a scorecard row: the per-evidence-kind measures. Every
/// field is optional and unknown extra fields are ignored, so a row from the
/// committed extract and from the full bakeoff both decode.
public struct ScorecardScores: Sendable, Equatable, Codable {
    public let chough: Int?
    public let specsync: Int?
    public let hi: Int?
    public let code: Int?
    public let swift: Int?
    public let gatesSafety: Int?
    public let reviewAccuracy: Int?
    public let writingAccuracy: Int?
    public let testPassRate: Int?
    public let toolCalls: Int?

    public init(
        chough: Int? = nil,
        specsync: Int? = nil,
        hi: Int? = nil,
        code: Int? = nil,
        swift: Int? = nil,
        gatesSafety: Int? = nil,
        reviewAccuracy: Int? = nil,
        writingAccuracy: Int? = nil,
        testPassRate: Int? = nil,
        toolCalls: Int? = nil
    ) {
        self.chough = chough
        self.specsync = specsync
        self.hi = hi
        self.code = code
        self.swift = swift
        self.gatesSafety = gatesSafety
        self.reviewAccuracy = reviewAccuracy
        self.writingAccuracy = writingAccuracy
        self.testPassRate = testPassRate
        self.toolCalls = toolCalls
    }

    public enum CodingKeys: String, CodingKey {
        case chough
        case specsync
        case hi
        case code
        case swift
        case gatesSafety = "gates_safety"
        case reviewAccuracy = "review_accuracy"
        case writingAccuracy = "writing_accuracy"
        case testPassRate = "test_pass_rate"
        case toolCalls = "tool_calls"
    }
}

/// One scorecard row: a scored evidence record (design §1/§4).
public struct ScorecardRow: Sendable, Equatable, Codable {
    public let ts: String?
    public let role: String?
    public let task: String?
    public let repo: String?
    public let minutes: Double?
    public let toolCalls: Int?
    public let toolErrors: Int?
    public let scores: ScorecardScores?
    public let confidence: ScorecardConfidence?
    public let notes: String?
    public let evidence: String?

    public init(
        ts: String? = nil,
        role: String? = nil,
        task: String? = nil,
        repo: String? = nil,
        minutes: Double? = nil,
        toolCalls: Int? = nil,
        toolErrors: Int? = nil,
        scores: ScorecardScores? = nil,
        confidence: ScorecardConfidence? = nil,
        notes: String? = nil,
        evidence: String? = nil
    ) {
        self.ts = ts
        self.role = role
        self.task = task
        self.repo = repo
        self.minutes = minutes
        self.toolCalls = toolCalls
        self.toolErrors = toolErrors
        self.scores = scores
        self.confidence = confidence
        self.notes = notes
        self.evidence = evidence
    }
}

// MARK: - Scorecard loading

/// Read one scorecard JSONL file (one JSON object per line) into rows.
public enum CharacterEvidence {
    /// Read the scorecard rows at `url`. A missing file throws
    /// `.missingScorecard`, an unreadable or malformed one `.unreadableScorecard`.
    public static func loadScorecardRows(from url: URL) throws -> [ScorecardRow] {
        guard FileManager.default.fileExists(atPath: url.path) else { throw CharacterError.missingScorecard(url.path) }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw CharacterError.unreadableScorecard(url.path)
        }
        var rows: [ScorecardRow] = []
        for line in contents.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            guard let data = trimmed.data(using: .utf8) else { throw CharacterError.unreadableScorecard(url.path) }
            do {
                rows.append(try JSONDecoder().decode(ScorecardRow.self, from: data))
            } catch {
                throw CharacterError.unreadableScorecard(url.path)
            }
        }
        return rows
    }

    /// The character-state store root: `~/.local/share/tob/characters/`, overridable
    /// with the `TOB_CHARACTERS` environment variable (tests pass a temp directory).
    public static func characterStoreRoot(env: String?, home: URL) -> URL {
        var raw = home.appendingPathComponent(".local/share/tob/characters", isDirectory: true).path
        if let env, !env.isEmpty {
            raw = env
        }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// Read one character's stored computed block; nil when it is not on disk.
    public static func loadStoredBlock(root: URL, characterId: String) -> CharacterStoredBlock? {
        let url = root.appendingPathComponent("\(characterId).json", isDirectory: false)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CharacterStoredBlock.self, from: data)
    }
}

// MARK: - Computation

/// The computed character block for one character from its evidence rows.
public enum CharacterCompute {
    /// Compute one character's block from its rows. Awards (depth, design
    /// §11.2/§11.3, ledger design §6): a `worker` row whose `scores.chough` is
    /// non-null and at least `config.completionMinChough` earns the completion
    /// award (one per `task` — the chough-session done tie, under which the
    /// chough-10 LEFT UNCOMMITTED row earns nothing), and each `reviewer` row
    /// earns the review-verdict award; the ledger events the character acted
    /// in add their own awards (design §4/§6, one award per
    /// `(beneficiary, kind, work-item)` over the union, so nothing double
    /// counts). The level and xp-to-next follow the configured curve (default:
    /// v0's base-100 sqrt). Every stat carries row-level provenance citations;
    /// an empty list means unknown.
    public static func state(
        character: Character,
        rows: [ScorecardRow],
        source: CharacterSource,
        config: CharacterConfig = .default,
        now: Date = Date(),
        ledgerEvents: [EvidenceLedgerEvent] = []
    ) -> CharacterState {
        let awards = Self.awards(
            character: character,
            rows: rows,
            source: source,
            ledgerEvents: ledgerEvents,
            config: config
        )

        var xp = 0
        var tasksCompleted = 0
        var tasksCompletedProvenance: [String] = []
        for award in awards where award.kind == "completion" {
            xp += award.value
            tasksCompleted += 1
            tasksCompletedProvenance.append(award.evidence)
        }
        for award in awards where award.kind == "review_verdict" {
            xp += award.value
        }
        // SOURCE 5 (usage-xp-1, REQ-core-41): a witnessed correct-usage row pays
        // 2; a capped (day-cap) row already arrives in the award list with its
        // honest 0-XP value (the capped row is plainly marked unwitnessed), so the
        // usage awards sum like any other award kind. Usage earns XP, not task
        // completions — tasksCompleted stays completion-only.
        for award in awards where award.kind == "usage" {
            xp += award.value
        }

        let level = CharacterMath.level(forXp: xp, base: config.base)
        let xpNext = CharacterMath.xpNext(forLevel: level, base: config.base)

        let codeValues = rows.map { $0.scores?.code.flatMap { Double($0) } }
        let reviewValues = rows.map { $0.scores?.reviewAccuracy.flatMap { Double($0) } }
        let writingValues = rows.map { $0.scores?.writingAccuracy.flatMap { Double($0) } }
        let processValues = rows.flatMap { row -> [Double?] in
            [
                row.scores?.chough.flatMap { Double($0) },
                row.scores?.specsync.flatMap { Double($0) },
                row.scores?.gatesSafety.flatMap { Double($0) },
            ].compactMap { $0 }
        }
        let testingValues = rows.map { $0.scores?.testPassRate.flatMap { Double($0) } }

        func count(_ values: [Double?]) -> Int { values.compactMap { $0 }.count }
        let codeRowCount = count(codeValues)
        let reviewRowCount = count(reviewValues)
        let writingRowCount = count(writingValues)
        let processRowCount = count(processValues)
        let testingRowCount = count(testingValues)

        let codeMean = CharacterMath.mean(codeValues)
        let reviewMean = CharacterMath.mean(reviewValues)
        let writingMean = CharacterMath.mean(writingValues)
        let processMean = CharacterMath.mean(processValues)
        let testingMean = CharacterMath.mean(testingValues)

        let codeMeanValue = CharacterMath.rounded(codeMean ?? 0, to: 1)
        let reviewMeanValue = CharacterMath.rounded(reviewMean ?? 0, to: 1)
        let writingMeanValue = CharacterMath.rounded(writingMean ?? 0, to: 1)
        let processMeanValue = CharacterMath.rounded(processMean ?? 0, to: 1)
        let testingMeanValue = CharacterMath.rounded(testingMean ?? 0, to: 1)

        // Skill bands come from the UNROUNDED means; the one-decimal rounding
        // is display only, so 89.96 stays in band 4 instead of landing in band
        // 5 via its rounded 90.0. The <3-row cap applies to every skill (the
        // cap is a ceiling, never a floor).
        let skills = [
            CharacterSkill(name: "code", level: CharacterMath.skillLevel(mean: codeMean, rowCount: codeRowCount), mean: codeMeanValue, rowCount: codeRowCount, capped: codeRowCount > 0 && codeRowCount < 3),
            CharacterSkill(name: "review", level: CharacterMath.skillLevel(mean: reviewMean, rowCount: reviewRowCount), mean: reviewMeanValue, rowCount: reviewRowCount, capped: reviewRowCount > 0 && reviewRowCount < 3),
            CharacterSkill(name: "process", level: CharacterMath.skillLevel(mean: processMean, rowCount: processRowCount), mean: processMeanValue, rowCount: processRowCount, capped: processRowCount > 0 && processRowCount < 3),
            CharacterSkill(name: "writing", level: CharacterMath.skillLevel(mean: writingMean, rowCount: writingRowCount), mean: writingMeanValue, rowCount: writingRowCount, capped: writingRowCount > 0 && writingRowCount < 3),
            CharacterSkill(name: "testing", level: CharacterMath.skillLevel(mean: testingMean, rowCount: testingRowCount), mean: testingMeanValue, rowCount: testingRowCount, capped: testingRowCount > 0 && testingRowCount < 3),
        ]

        // Provenance (design §11.4): row-level citations — the rows behind the
        // number, 1-based line number, the row's own `ts`. An empty list means
        // unknown (design §1: absence of evidence is null, never an invented
        // number).
        let reviewRowIndices = rows.indices.filter { rows[$0].scores?.reviewAccuracy != nil }
        let testRowIndices = rows.indices.filter { rows[$0].scores?.testPassRate != nil }
        let reviewAccuracyValue = reviewRowIndices.isEmpty ? nil : CharacterMath.rounded((reviewMean ?? 0) / 100, to: 2)
        let testPassRateValue = testRowIndices.isEmpty ? nil : CharacterMath.rounded((testingMean ?? 0) / 100, to: 2)

        let stats = [
            CharacterStat(name: "review_accuracy", value: reviewAccuracyValue, provenance: reviewRowIndices.map { CharacterCompute.citation(index: $0, row: rows[$0], source: source) }),
            CharacterStat(name: "test_pass_rate", value: testPassRateValue, provenance: testRowIndices.map { CharacterCompute.citation(index: $0, row: rows[$0], source: source) }),
            CharacterStat(name: "gate_discipline", value: nil, provenance: []),
            CharacterStat(name: "throughput_tok_s", value: nil, provenance: []),
        ]

        return CharacterState(
            name: character.id,
            level: level,
            xp: xp,
            xpNext: xpNext,
            skills: skills,
            stats: stats,
            tasksCompleted: tasksCompleted,
            tasksCompletedProvenance: tasksCompletedProvenance,
            sources: source,
            computedAt: CharacterMath.iso8601(now)
        )
    }

    /// The deduplicated award list feeding one character: the scorecard rows
    /// (the v0 proxy) plus the ledger events (design §6), one award per
    /// `(beneficiary, kind, work-item)` over the union — nothing double counts.
    static func awards(
        character: Character,
        rows: [ScorecardRow],
        source: CharacterSource,
        ledgerEvents: [EvidenceLedgerEvent],
        config: CharacterConfig
    ) -> [EvidenceAward] {
        var awards: [EvidenceAward] = []
        var seen = Set<String>()
        func pay(_ beneficiary: String, _ kind: String, _ workItem: String, _ value: Int, _ evidence: String) {
            let key = "\(beneficiary)|\(kind)|\(workItem)"
            guard seen.insert(key).inserted else { return }
            awards.append(EvidenceAward(beneficiary: beneficiary, kind: kind, workItem: workItem, value: value, evidence: evidence))
        }
        for (index, row) in rows.enumerated() {
            if row.role == "worker", let chough = row.scores?.chough, chough >= config.completionMinChough {
                let workItem = row.task ?? ""
                if !workItem.isEmpty {
                    pay(character.id, "completion", workItem, config.completionAward, CharacterCompute.citation(index: index, row: row, source: source))
                }
            }
            if row.role == "reviewer" {
                let workItem = row.task ?? ""
                pay(character.id, "review_verdict", workItem, config.reviewVerdictAward, CharacterCompute.citation(index: index, row: row, source: source))
            }
        }
        for event in ledgerEvents.sorted(by: { $0.seq < $1.seq }) where event.actor == character.id {
            guard let value = EvidenceLedger.awardValue(forEvent: event, config: config) else { continue }
            // SOURCE 2 (witnessed-turn rule): an unwitnessed bare done earns the
            // 0-XP unwitnessed row, not a task completion — it pays nothing and
            // never counts a task done.
            if event.kind == "completion" && !event.witnessed { continue }
            pay(character.id, event.kind, event.workItem, value, event.evidence)
        }
        return awards
    }

    /// The row-level citation of one scorecard row: `scorecard:<file>:<row>:<ts>`
    /// (1-based line number, the row's own `ts`; a row without a `ts` cites `?`).
    static func citation(index: Int, row: ScorecardRow, source: CharacterSource) -> String {
        return "scorecard:\(source.scorecardPath):\(index + 1):\(row.ts ?? "?")"
    }
}

// MARK: - Profile front matter (depth: design §3/§11.1)

/// The computed `character:` block (exactly the design §3 shape): the
/// timestamp, the level numbers, the five skills, the five stats and the
/// five provenance lists. A null stat is `nil` with an empty provenance list
/// (design §1/§3).
public struct CharacterBlock: Sendable, Equatable, Codable {
    public let computed: String?
    public let level: Int
    public let xp: Int
    public let xpNext: Int
    public let skills: [String: Int]
    public let stats: [String: Double?]
    public let provenance: [String: [String]]

    public init(
        computed: String?,
        level: Int,
        xp: Int,
        xpNext: Int,
        skills: [String: Int],
        stats: [String: Double?],
        provenance: [String: [String]]
    ) {
        self.computed = computed
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.skills = skills
        self.stats = stats
        self.provenance = provenance
    }
}

/// One profile's front matter: the hand-written entries (opaque, preserved
/// verbatim for round-trip), the parsed `character_config:` block, the parsed
/// `character:` block, and the body after the closing `---` (verbatim).
public struct CharacterFrontMatter: Sendable, Equatable {
    /// A hand-written front-matter entry: the key, the rest of its line, and
    /// the verbatim indented lines under it (lists, nested maps, comments).
    public struct HandWritten: Sendable, Equatable {
        public let key: String
        public let value: String
        public let indented: [String]

        public init(key: String, value: String, indented: [String]) {
            self.key = key
            self.value = value
            self.indented = indented
        }
    }

    public let handWritten: [HandWritten]
    public let config: CharacterConfig?
    public let character: CharacterBlock?
    public let body: String
    public let hasFrontMatter: Bool

    public init(
        handWritten: [HandWritten] = [],
        config: CharacterConfig? = nil,
        character: CharacterBlock? = nil,
        body: String = "",
        hasFrontMatter: Bool = false
    ) {
        self.handWritten = handWritten
        self.config = config
        self.character = character
        self.body = body
        self.hasFrontMatter = hasFrontMatter
    }
}

/// Parse and emit profile front matter (design §3/§11.1). Hand-written keys
/// are lenient (any value, preserved verbatim); the `character_config:` and
/// `character:` blocks are strict (unknown or duplicate keys inside are
/// plain errors). The emitter is canonical: 2-space indent, fixed key order,
/// hand-written entries in original order, structured blocks after them.
/// Round-trip contract: for every parseable text `t`,
/// `emit(parse(emit(parse(t)))) == emit(parse(t))`, and canonical text
/// re-emits byte-identical.
public enum CharacterFrontMatterParser {
    /// Parse one profile's text. A file without a leading `---` parses as
    /// empty front matter (the whole text is the body).
    public static func parse(_ text: String) throws -> CharacterFrontMatter {
        try parse(text, path: "<profile>")
    }

    public static func parse(_ text: String, path: String) throws -> CharacterFrontMatter {
        let lines = text.components(separatedBy: "\n")
        guard let first = lines.first, first.trimmingCharacters(in: .whitespaces) == "---" else {
            return CharacterFrontMatter(body: text, hasFrontMatter: false)
        }
        guard let closing = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else {
            throw CharacterError.profileParse("\(path): unterminated front matter (no closing ---)")
        }
        let entries = Array(lines[1..<closing])
        let body = lines.dropFirst(closing + 1).joined(separator: "\n")

        var handWritten: [CharacterFrontMatter.HandWritten] = []
        var config: CharacterConfig?
        var character: CharacterBlock?
        var seenKeys = Set<String>()
        var i = 0
        while i < entries.count {
            let line = entries[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { i += 1; continue }
            guard !line.hasPrefix(" "), !line.hasPrefix("\t") else {
                throw CharacterError.profileParse("\(path): front matter line \(i + 2) is indented outside a block: \(trimmed)")
            }
            guard let colon = line.firstIndex(of: ":") else {
                throw CharacterError.profileParse("\(path): front matter line \(i + 2) is not a `key: value` entry: \(trimmed)")
            }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty, key.first.map({ $0.isLetter || $0 == "_" }) == true else {
                throw CharacterError.profileParse("\(path): front matter line \(i + 2) has an invalid key: \(trimmed)")
            }
            if seenKeys.contains(key) {
                throw CharacterError.profileParse("\(path): duplicate key \"\(key)\" in front matter")
            }
            seenKeys.insert(key)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            i += 1
            var indented: [String] = []
            while i < entries.count {
                let next = entries[i]
                if next.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || next.hasPrefix(" ") || next.hasPrefix("\t") {
                    indented.append(next)
                    i += 1
                    continue
                }
                break
            }
            switch key {
            case "character_config":
                config = try CharacterFrontMatterParser.parseConfig(indented, path: path)
            case "character":
                character = try CharacterFrontMatterParser.parseBlock(indented, path: path)
            default:
                handWritten.append(CharacterFrontMatter.HandWritten(key: key, value: value, indented: indented))
            }
        }
        return CharacterFrontMatter(handWritten: handWritten, config: config, character: character, body: body, hasFrontMatter: true)
    }

    /// The canonical emit: `---`, the hand-written entries in original order,
    /// the structured blocks (when present), `---`, the body verbatim. A file
    /// parsed without front matter emits back exactly its body.
    public static func emit(_ matter: CharacterFrontMatter) -> String {
        guard matter.hasFrontMatter else { return matter.body }
        var out: [String] = ["---"]
        for entry in matter.handWritten {
            out.append(entry.value.isEmpty ? "\(entry.key):" : "\(entry.key): \(entry.value)")
            out.append(contentsOf: entry.indented)
        }
        if let config = matter.config {
            out.append("character_config:")
            out.append("  level_curve:")
            out.append("    curve: \(config.curve)")
            out.append("    base: \(config.base)")
            out.append("  xp_awards:")
            out.append("    completion: \(config.completionAward)")
            out.append("    review_verdict: \(config.reviewVerdictAward)")
            out.append("    completion_min_chough: \(config.completionMinChough)")
        }
        if let block = matter.character {
            out.append("character:")
            if let computed = block.computed {
                out.append("  computed: \"\(CharacterFrontMatterParser.escapeString(computed))\"")
            }
            out.append("  level: \(block.level)")
            out.append("  xp: \(block.xp)")
            out.append("  xp_next: \(block.xpNext)")
            out.append("  skills:")
            for name in ["code", "review", "process", "writing", "testing"] where block.skills[name] != nil {
                out.append("    \(name): \(block.skills[name]!)")
            }
            out.append("  stats:")
            for name in ["review_accuracy", "test_pass_rate", "gate_discipline", "throughput_tok_s", "tasks_completed"] {
                let value: Double? = block.stats[name] ?? nil
                if let value {
                    out.append("    \(name): \(CharacterFrontMatterParser.formatDouble(value))")
                } else {
                    out.append("    \(name): null")
                }
            }
            out.append("  provenance:")
            for name in ["review_accuracy", "test_pass_rate", "gate_discipline", "throughput_tok_s", "tasks_completed"] {
                let list = block.provenance[name] ?? []
                out.append("    \(name): [\(list.map { "\"\(CharacterFrontMatterParser.escapeString($0))\"" }.joined(separator: ", "))]")
            }
        }
        out.append("---")
        out.append(matter.body)
        return out.joined(separator: "\n")
    }

    // MARK: strict block parsing

    private static func parseConfig(_ lines: [String], path: String) throws -> CharacterConfig {
        var curve: String?
        var base: Int?
        var completion: Int?
        var reviewVerdict: Int?
        var completionMinChough: Int?
        var section: String?
        var seen = Set<String>()
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            guard let colon = line.firstIndex(of: ":") else {
                throw CharacterError.profileParse("\(path): character_config line is not `key: value`: \(line)")
            }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            let indent = raw.prefix(while: { $0 == " " }).count
            if indent <= 2 {
                guard value.isEmpty else {
                    throw CharacterError.profileParse("\(path): character_config.\"\(key)\" must be a section, not \(value)")
                }
                guard key == "level_curve" || key == "xp_awards" else {
                    throw CharacterError.profileParse("\(path): unknown key \"\(key)\" in character_config")
                }
                if !seen.insert(key).inserted {
                    throw CharacterError.profileParse("\(path): duplicate key \"\(key)\" in character_config")
                }
                section = key
            } else {
                guard let section else {
                    throw CharacterError.profileParse("\(path): character_config key \"\(key)\" outside a section")
                }
                let field = "\(section).\(key)"
                if !seen.insert(field).inserted {
                    throw CharacterError.profileParse("\(path): duplicate key \"\(field)\" in character_config")
                }
                switch (section, key) {
                case ("level_curve", "curve"):
                    curve = try CharacterFrontMatterParser.unquote(value, path: path, field: field)
                case ("level_curve", "base"):
                    base = try CharacterFrontMatterParser.intValue(value, path: path, field: field)
                case ("xp_awards", "completion"):
                    completion = try CharacterFrontMatterParser.intValue(value, path: path, field: field)
                case ("xp_awards", "review_verdict"):
                    reviewVerdict = try CharacterFrontMatterParser.intValue(value, path: path, field: field)
                case ("xp_awards", "completion_min_chough"):
                    completionMinChough = try CharacterFrontMatterParser.intValue(value, path: path, field: field)
                default:
                    throw CharacterError.profileParse("\(path): unknown key \"\(key)\" in character_config.\(section)")
                }
            }
        }
        // Validate through the throwing init: a bad value names key and value.
        return try CharacterConfig(
            curve: curve ?? CharacterConfig.default.curve,
            base: base ?? CharacterConfig.default.base,
            completionAward: completion ?? CharacterConfig.default.completionAward,
            reviewVerdictAward: reviewVerdict ?? CharacterConfig.default.reviewVerdictAward,
            completionMinChough: completionMinChough ?? CharacterConfig.default.completionMinChough
        )
    }

    private static func parseBlock(_ lines: [String], path: String) throws -> CharacterBlock {
        var computed: String?
        var level: Int?
        var xp: Int?
        var xpNext: Int?
        var skills: [String: Int] = [:]
        var stats: [String: Double?] = [:]
        var provenance: [String: [String]] = [:]
        var section: String?
        var seen = Set<String>()
        var seenSub = Set<String>()
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            guard let colon = line.firstIndex(of: ":") else {
                throw CharacterError.profileParse("\(path): character line is not `key: value`: \(line)")
            }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            let indent = raw.prefix(while: { $0 == " " }).count
            if indent <= 2 {
                if key == "computed" {
                    if !seen.insert(key).inserted { throw duplicate(key, in: "character", path: path) }
                    computed = try CharacterFrontMatterParser.unquote(value, path: path, field: "character.computed")
                } else if ["level", "xp", "xp_next"].contains(key) {
                    if !seen.insert(key).inserted { throw duplicate(key, in: "character", path: path) }
                    switch key {
                    case "level": level = try intValue(value, path: path, field: "character.level")
                    case "xp": xp = try intValue(value, path: path, field: "character.xp")
                    case "xp_next": xpNext = try intValue(value, path: path, field: "character.xp_next")
                    default: break
                    }
                } else if ["skills", "stats", "provenance"].contains(key) {
                    guard value.isEmpty else {
                        throw CharacterError.profileParse("\(path): character.\"\(key)\" must be a section, not \(value)")
                    }
                    if !seen.insert(key).inserted { throw duplicate(key, in: "character", path: path) }
                    section = key
                } else {
                    throw CharacterError.profileParse("\(path): unknown key \"\(key)\" in character")
                }
            } else {
                guard let section else {
                    throw CharacterError.profileParse("\(path): character key \"\(key)\" outside a section")
                }
                let field = "character.\(section).\(key)"
                // Strict sub-sections: only the five canonical design §3 names,
                // no duplicates — the emitter's fixed-name loops would drop
                // anything else silently on re-emit.
                let allowed = section == "skills" ? Self.skillNames : Self.statNames
                if !allowed.contains(key) {
                    throw CharacterError.profileParse("\(path): unknown key \"\(key)\" in character.\(section)")
                }
                if !seenSub.insert(field).inserted {
                    throw CharacterError.profileParse("\(path): duplicate key \"\(field)\" in character.\(section)")
                }
                switch section {
                case "skills":
                    skills[key] = try intValue(value, path: path, field: field)
                case "stats":
                    if value == "null" { stats[key] = nil } else {
                        guard let double = Double(try CharacterFrontMatterParser.unquote(value, path: path, field: field)) else {
                            throw CharacterError.profileParse("\(path): invalid value for \(field): \(value) (expected a number or null)")
                        }
                        stats[key] = double
                    }
                case "provenance":
                    provenance[key] = try parseInlineList(value, path: path, field: field)
                default:
                    throw CharacterError.profileParse("\(path): unknown section \"\(section)\" in character")
                }
            }
        }
        guard let level, let xp, let xpNext else {
            throw CharacterError.profileParse("\(path): character block needs level, xp and xp_next")
        }
        return CharacterBlock(computed: computed, level: level, xp: xp, xpNext: xpNext, skills: skills, stats: stats, provenance: provenance)
    }

    // MARK: scalar helpers

    /// The five canonical design §3 skill and stat names; the strict
    /// sub-sections of `parseBlock` accept nothing else.
    private static let skillNames = ["code", "review", "process", "writing", "testing"]
    private static let statNames = ["review_accuracy", "test_pass_rate", "gate_discipline", "throughput_tok_s", "tasks_completed"]

    private static func duplicate(_ key: String, in block: String, path: String) -> CharacterError {
        CharacterError.profileParse("\(path): duplicate key \"\(key)\" in \(block)")
    }

    /// Strip one pair of surrounding double quotes and unescape the body
    /// (quoted scalars carry the same escapes as list entries, so parse and
    /// emit are symmetric and the round-trip is byte-stable for every
    /// parseable text). Bare values pass through literally; a dangling
    /// escape inside a quoted scalar is a plain parse error.
    private static func unquote(_ value: String, path: String, field: String) throws -> String {
        let v = value.trimmingCharacters(in: .whitespaces)
        guard v.count >= 2, v.hasPrefix("\""), v.hasSuffix("\"") else { return v }
        return try unescapeQuoted(String(v.dropFirst().dropLast()), path: path, field: field)
    }

    private static func intValue(_ value: String, path: String, field: String) throws -> Int {
        let v = try unquote(value, path: path, field: field)
        guard let int = Int(v) else {
            throw CharacterError.profileParse("\(path): invalid integer for \(field): \(value)")
        }
        return int
    }

    /// An inline list of double-quoted strings: `[]` or `["a", "b"]`.
    private static func parseInlineList(_ value: String, path: String, field: String) throws -> [String] {
        let v = value.trimmingCharacters(in: .whitespaces)
        guard v.hasPrefix("["), v.hasSuffix("]") else {
            throw CharacterError.profileParse("\(path): invalid list for \(field): \(value) (expected [] or [\"a\", \"b\"])")
        }
        let inner = v.dropFirst().dropLast().trimmingCharacters(in: .whitespaces)
        if inner.isEmpty { return [] }
        var items: [String] = []
        var current = ""
        var inQuotes = false
        var escaped = false
        for ch in inner {
            if escaped { current.append(ch); escaped = false; continue }
            if ch == "\\" && inQuotes { current.append(ch); escaped = true; continue }
            if ch == "\"" { inQuotes.toggle(); current.append(ch); continue }
            if ch == "," && !inQuotes { items.append(current); current = ""; continue }
            current.append(ch)
        }
        guard !inQuotes else {
            throw CharacterError.profileParse("\(path): unterminated string in list for \(field): \(value)")
        }
        items.append(current)
        var result: [String] = []
        for item in items {
            let t = item.trimmingCharacters(in: .whitespaces)
            guard t.count >= 2, t.hasPrefix("\""), t.hasSuffix("\"") else {
                throw CharacterError.profileParse("\(path): list entries for \(field) must be double-quoted strings: \(value)")
            }
            result.append(try unescapeQuoted(String(t.dropFirst().dropLast()), path: path, field: field))
        }
        return result
    }

    private static func unescapeQuoted(_ body: String, path: String, field: String) throws -> String {
        var out = ""
        var escaped = false
        for ch in body {
            if escaped { out.append(ch); escaped = false; continue }
            if ch == "\\" { escaped = true; continue }
            out.append(ch)
        }
        guard !escaped else {
            throw CharacterError.profileParse("\(path): dangling escape in quoted string for \(field)")
        }
        return out
    }

    /// Escape a string for a canonical double-quoted scalar.
    static func escapeString(_ text: String) -> String {
        var out = ""
        for ch in text {
            if ch == "\\" || ch == "\"" { out.append("\\") }
            out.append(ch)
        }
        return out
    }

    /// The canonical shortest round-trip form of a double (`0.6`, not `0.600`).
    static func formatDouble(_ value: Double) -> String {
        return "\(value)"
    }
}

// MARK: - Party line

/// The resolved party of one character: the quest it belongs to, or none.
public struct CharacterPartyLine: Sendable, Equatable {
    public let questId: String?
    public let memberIds: [String]

    public init(questId: String?, memberIds: [String]) {
        self.questId = questId
        self.memberIds = memberIds
    }
}

// MARK: - Rendering

/// The pure panel renderer: `CharacterState` + party + terminal capability → lines.
public enum CharacterPanelRenderer {
    /// The roster line: `<NAME> Lv <level> · <xp>/<xpNext> xp`.
    public static func rosterLine(for state: CharacterState) -> String {
        return "\(state.name.uppercased()) Lv \(state.level) · \(state.xp)/\(state.xpNext) xp"
    }

    /// The full sheet lines for one character: roster, skills, stats, party, log.
    public static func panelLines(
        for state: CharacterState,
        party: CharacterPartyLine,
        log: String?,
        ascii: Bool = false,
        stale: Bool = false
    ) -> [String] {
        let roster = CharacterPanelRenderer.rosterLine(for: state)
        var lines: [String] = [roster]
        if stale {
            lines.append(ascii
                ? "+- computed  ? stale: stored block differs from the fresh computation or is older than the newest evidence"
                : "├─ computed  ⚠ stale: stored block differs from the fresh computation or is older than the newest evidence")
        }
        let skillParts = state.skills.map { skill -> String in
            let bar = CharacterPanelRenderer.bar(skill.level, ascii: ascii)
            let annotation = skill.capAnnotation.map { " (\($0))" } ?? ""
            return "\(skill.name) \(bar) \(skill.level)\(annotation)"
        }
        let skillsValue = skillParts.joined(separator: " · ")
        let reviewStat = state.stats.first(where: { $0.name == "review_accuracy" })
        let testsStat = state.stats.first(where: { $0.name == "test_pass_rate" })
        let statsValue = "review-accuracy \(CharacterPanelRenderer.percent(reviewStat?.value)) · tests \(CharacterPanelRenderer.percent(testsStat?.value)) · gate-discipline n/a · throughput n/a"
        lines.append(ascii ? "+- skills   \(skillsValue)" : "├─ skills   \(skillsValue)")
        lines.append(ascii ? "+- stats    \(statsValue)" : "├─ stats    \(statsValue)")
        // Per-stat provenance lines (design §11.4/§11.5): one line per stat
        // with a non-empty citation list, in stat order, then tasks_completed.
        for stat in state.stats where !stat.provenance.isEmpty {
            lines.append("│          \(stat.name): \(stat.provenance.joined(separator: ", "))")
        }
        if !state.tasksCompletedProvenance.isEmpty {
            lines.append("│          tasks_completed: \(state.tasksCompletedProvenance.joined(separator: ", "))")
        }
        lines.append(ascii ? "+- party    party: \(party.questId ?? "none")" : "├─ party    party: \(party.questId ?? "none")")
        lines.append(ascii ? "+- log      \(log ?? "no recorded activity")" : "└─ log      \(log ?? "no recorded activity")")
        return ascii ? lines.map { CharacterPanelRenderer.asciiify($0) } : lines
    }

    /// The bar for a skill level: 5 cells, filled up to the level, `░` empty.
    public static func bar(_ level: Int, ascii: Bool = false) -> String {
        let filled = min(max(level, 0), 5)
        let filledChar = ascii ? "#" : "█"
        let emptyChar = ascii ? "." : "░"
        return String(repeating: filledChar, count: filled) + String(repeating: emptyChar, count: 5 - filled)
    }

    /// The review-accuracy percentage for a stat value (a fraction 0–1).
    public static func percent(_ value: Double?) -> String {
        guard let value else { return "n/a" }
        return String(format: "%.0f", value * 100) + "%"
    }

    /// The plain-ASCII translation of a panel: `+`, `-`, `|` edges, `#`/`.` bars, no emoji.
    public static func asciiify(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for character in text {
            let scalar = character.unicodeScalars.first
            let value = scalar?.value ?? 0
            var asciiValue: Int? = nil
            switch value {
            case 0x251C, 0x2514: asciiValue = 0x2B // "+"
            case 0x2500: asciiValue = 0x2D // "-"
            case 0x2502: asciiValue = 0x7C // "|"
            case 0x2588: asciiValue = 0x23 // "#"
            case 0x2591: asciiValue = 0x2E // "."
            case 0x2692: asciiValue = 0x46 // "F"
            case 0x1F319: asciiValue = 0x51 // "Q"
            case 0x1F52E: asciiValue = 0x47 // "G"
            case 0x26A0: asciiValue = 0x3F // "?"
            default: break
            }
            if let asciiValue {
                out.unicodeScalars.append(Unicode.Scalar(asciiValue)!)
            } else if let scalar, scalar.value < 128 {
                out.unicodeScalars.append(scalar)
            } else {
                out.unicodeScalars.append(Unicode.Scalar(0x2D)!) // "-"
            }
        }
        return out
    }
}
