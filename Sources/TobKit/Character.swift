import Foundation

/**
 * Character layer v0 — the pure evidence core behind `tob agent status`.
 *
 * One rule (design §1): every stat is computed from evidence, nothing is
 * hand-set. A missing piece of evidence renders `unknown` (null + empty
 * provenance), never an invented number.
 *
 * v0 computes read-only from existing data only: scorecard rows plus the
 * party line over the quest store. No ledger, no writes to the character
 * state store, no live harness state. XP is display-only (design §4).
 */

public enum CharacterError: Error, Equatable, CustomStringConvertible {
    case unknownPanel(String)
    case missingScorecard(String)
    case unreadableScorecard(String)

    public var description: String {
        switch self {
        case .unknownPanel(let name):
            return "unknown character panel: \(name) (known panels: glm53, qwen38, flint)"
        case .missingScorecard(let path):
            return "scorecard not found: \(path) (pass --scorecard <path>)"
        case .unreadableScorecard(let path):
            return "scorecard unreadable: \(path) (check the file is JSONL, or pass --scorecard <path>)"
        }
    }
}

// MARK: - Sources

/// Where a character's computed numbers came from: the scorecard path they
/// were recomputed from and how many rows that file held.
public struct CharacterSource: Sendable, Equatable, Codable {
    public let scorecardPath: String
    public let rowCount: Int

    public init(scorecardPath: String, rowCount: Int) {
        self.scorecardPath = scorecardPath
        self.rowCount = rowCount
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

    public init(
        computed: String? = nil,
        level: Int? = nil,
        xp: Int? = nil,
        xpNext: Int? = nil,
        skills: [CharacterSkill]? = nil,
        stats: [CharacterStat]? = nil,
        tasksCompleted: Int? = nil
    ) {
        self.computed = computed
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.skills = skills
        self.stats = stats
        self.tasksCompleted = tasksCompleted
    }

    /// Whether the stored block differs from a freshly computed one.
    public func differsFrom(_ state: CharacterState) -> Bool {
        if level != state.level || xp != state.xp || xpNext != state.xpNext { return true }
        if tasksCompleted != state.tasksCompleted { return true }
        if let storedSkills = skills, storedSkills != state.skills { return true }
        if let storedStats = stats, storedStats != state.stats { return true }
        return false
    }
}

// MARK: - Characters

/// One seated character: the agent identity the panel renders.
public struct Character: Sendable, Equatable, Codable {
    public let id: String
    public let displayName: String
    public let glyph: String
    public let modelId: String
    public let seat: String?

    public init(id: String, displayName: String, glyph: String, modelId: String, seat: String? = nil) {
        self.id = id
        self.displayName = displayName
        self.glyph = glyph
        self.modelId = modelId
        self.seat = seat
    }

    /// The seated characters of the local model team (design §2).
    public static let seated: [Character] = [
        Character(id: "glm53", displayName: "GLM-5.3-Flash", glyph: "🔮", modelId: "omlx/GLM-5.3-Flash-oQ4e-mtp", seat: "none"),
        Character(id: "qwen38", displayName: "Qwen3.8 27B", glyph: "🌙", modelId: "omlx/Qwen3.8-27B-oQ6e-mtp", seat: "qwen"),
        Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint"),
    ]
}

// MARK: - Math

/// The pure XP / level / skill-band rules of design §4.
public enum CharacterMath: Sendable {
    /// `floor(sqrt(max(0, xp) / 100))` — the level formula, with the `max(0, …)`
    /// clamp that keeps a negative XP total from producing a NaN level.
    public static func level(forXp xp: Int) -> Int {
        let value = (Double(max(0, xp)) / 100).squareRoot()
        return Int(value.rounded(.down))
    }

    /// The next level's xp threshold: `(level + 1)² · 100`.
    public static func xpNext(forLevel level: Int) -> Int {
        let base = Double(level) + 1
        let threshold = base * base * 100
        return Int(threshold)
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
    /// Compute one character's block from its rows. v0 awards: a worker row
    /// whose `scores.chough` is non-null and ≥ 50 earns 40 XP (the chough-session
    /// done tie; the chough-10 LEFT UNCOMMITTED row earns nothing), and each
    /// `reviewer` row earns 15 XP. One award per (beneficiary, evidence-kind,
    /// work-item).
    public static func state(
        character: Character,
        rows: [ScorecardRow],
        source: CharacterSource,
        now: Date = Date()
    ) -> CharacterState {
        var xp = 0
        var tasksCompleted = 0
        var completionWorkItems = Set<String>()
        for row in rows {
            if row.role == "worker", let chough = row.scores?.chough, chough >= 50 {
                let workItem = row.task ?? ""
                if !workItem.isEmpty, !completionWorkItems.insert(workItem).inserted { continue }
                xp += 40
                tasksCompleted += 1
            }
            if row.role == "reviewer" { xp += 15 }
        }

        let level = CharacterMath.level(forXp: xp)
        let xpNext = CharacterMath.xpNext(forLevel: level)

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
        // 5 via its rounded 90.0.
        let skills = [
            CharacterSkill(name: "code", level: CharacterMath.skillLevel(mean: codeMean, rowCount: codeRowCount), mean: codeMeanValue, rowCount: codeRowCount, capped: codeRowCount > 0 && codeRowCount < 3),
            CharacterSkill(name: "review", level: CharacterMath.skillLevel(mean: reviewMean, rowCount: reviewRowCount), mean: reviewMeanValue, rowCount: reviewRowCount, capped: reviewRowCount > 0 && reviewRowCount < 3),
            CharacterSkill(name: "process", level: CharacterMath.skillLevel(mean: processMean, rowCount: processRowCount), mean: processMeanValue, rowCount: processRowCount, capped: false),
            CharacterSkill(name: "writing", level: CharacterMath.skillLevel(mean: writingMean, rowCount: writingRowCount), mean: writingMeanValue, rowCount: writingRowCount, capped: writingRowCount > 0 && writingRowCount < 3),
            CharacterSkill(name: "testing", level: CharacterMath.skillLevel(mean: testingMean, rowCount: testingRowCount), mean: testingMeanValue, rowCount: testingRowCount, capped: false),
        ]

        let reviewAccuracyValue = reviewRowCount > 0 ? CharacterMath.rounded((reviewMean ?? 0) / 100, to: 2) : nil
        let reviewAccuracyProvenance = reviewRowCount > 0 ? [source.scorecardPath] : []

        let stats = [
            CharacterStat(name: "review_accuracy", value: reviewAccuracyValue, provenance: reviewAccuracyProvenance),
            CharacterStat(name: "test_pass_rate", value: nil, provenance: []),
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
            sources: source,
            computedAt: CharacterMath.iso8601(now)
        )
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
        let statsValue: String
        if let stat = state.stats.first(where: { $0.name == "review_accuracy" }), let value = stat.value {
            statsValue = "review-accuracy \(CharacterPanelRenderer.percent(value)) · tests n/a · gate-discipline n/a · throughput n/a"
        } else {
            statsValue = "review-accuracy n/a · tests n/a · gate-discipline n/a · throughput n/a"
        }
        lines.append(ascii ? "+- skills   \(skillsValue)" : "├─ skills   \(skillsValue)")
        lines.append(ascii ? "+- stats    \(statsValue)" : "├─ stats    \(statsValue)")
        if let stat = state.stats.first(where: { $0.name == "review_accuracy" }), !stat.provenance.isEmpty {
            lines.append("│          provenance: \(stat.provenance.joined(separator: ", "))")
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
