import Foundation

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

    // MARK: - the classic curve (REQ-core-26, Leif 2026-12-10)

    /// The level cap on the classic curve.
    public static let classicLevelCap = 99

    /// The cumulative xp needed to REACH `level` on the classic curve:
    /// `floor(sum_{n=1}^{L-1} floor(n + 300 * 2^(n/7)) / 4)` — level 1 begins
    /// at 0 xp, level 2 at 83, level 3 at 174, level 99 at 13,034,431.
    /// Direct summation per call (L ≤ 99, so it stays cheap). Levels below 1
    /// and above the cap are total: below 1 gives 0, above the cap gives the
    /// level-99 threshold.
    public static func classicXP(forLevel level: Int) -> Int {
        let top = min(max(level, 1), classicLevelCap) - 1
        guard top >= 1 else { return 0 }
        var total = 0
        for n in 1...top {
            let term = Int((Double(n) + 300 * pow(2, Double(n) / 7)).rounded(.down))
            total += term
        }
        return total / 4
    }

    /// The level for a total xp on the named curve (REQ-core-26): `sqrt`
    /// keeps `floor(sqrt(max(0, xp) / base))`; `classic` returns the highest
    /// level whose threshold is at most the xp (level 1 at 0 xp), capped at
    /// 99. An unknown curve is total: it computes level 0 rather than trapping
    /// (the config validation refuses it first).
    public static func level(forXp xp: Int, curve: String, base: Int) -> Int {
        switch curve {
        case "classic":
            var level = 1
            while level < classicLevelCap && classicXP(forLevel: level + 1) <= max(0, xp) {
                level += 1
            }
            return level
        case "sqrt":
            return level(forXp: xp, base: base)
        default:
            return 0
        }
    }

    /// The next level's xp threshold on the named curve (REQ-core-26): on
    /// `classic` the next level's threshold (at the 99 cap, the level-99
    /// threshold itself); on `sqrt` the base*(level+1)² shape.
    public static func xpNext(forLevel level: Int, curve: String, base: Int) -> Int {
        switch curve {
        case "classic":
            let next = min(max(level, 1), classicLevelCap - 1) + 1
            return classicXP(forLevel: next)
        case "sqrt":
            return xpNext(forLevel: level, base: base)
        default:
            return 0
        }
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
    /// the classic curve, REQ-core-26; `curve: sqrt` keeps v0's base-100
    /// shape). Runtime sources (requests, tokens-per-second) add their xp to
    /// the evidence total before the level is computed; they never write the
    /// ledger. Every stat carries row-level provenance citations; an empty
    /// list means unknown.
    public static func state(
        character: Character,
        rows: [ScorecardRow],
        source: CharacterSource,
        config: CharacterConfig = .default,
        now: Date = Date(),
        ledgerEvents: [EvidenceLedgerEvent] = [],
        xpSources: XpSourcesConfig = .default,
        runtime: CharacterRuntimeSources? = nil,
        liveSeats: Set<String>? = nil
    ) -> CharacterState {
        let awards = Self.awards(
            character: character,
            rows: rows,
            source: source,
            ledgerEvents: ledgerEvents,
            config: config,
            xp: xpSources,
            liveSeats: liveSeats
        )

        // REQ-core-26: the evidence total is the scorecard proxy awards PLUS
        // the ledger awards of REQ-core-38/41 — completion, review_verdict AND
        // usage all count into the level XP (corvid-agent round-7 item 1:
        // usage awards were silently dropped before this fix; the tob-use bar
        // is the VIEW over the same awards, never a second payment).
        var xp = 0
        var tasksCompleted = 0
        var tasksCompletedProvenance: [String] = []
        for award in awards {
            xp += award.value
            if award.kind == "completion" {
                tasksCompleted += 1
                tasksCompletedProvenance.append(award.evidence)
            }
        }

        let runtimeXP = runtime?.xp ?? 0
        let level = CharacterMath.level(forXp: xp + runtimeXP, curve: config.curve, base: config.base)
        let xpNext = CharacterMath.xpNext(forLevel: level, curve: config.curve, base: config.base)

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
            xp: xp + runtimeXP,
            xpNext: xpNext,
            skills: skills,
            stats: stats,
            tasksCompleted: tasksCompleted,
            tasksCompletedProvenance: tasksCompletedProvenance,
            sources: source,
            computedAt: CharacterMath.iso8601(now),
            xpSources: runtime?.bars ?? []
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
        config: CharacterConfig,
        xp: XpSourcesConfig = .default,
        liveSeats: Set<String>? = nil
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
        // Round-2 review finding M3: the [names] map pays LEGACY ledger actor
        // names to their current seats — it must never steal a live seat's own
        // rows. When the raw actor name is itself a live roster seat id, read
        // it as itself, map or no map.
        func resolvedActor(_ raw: String) -> String {
            if let liveSeats, liveSeats.contains(raw) { return raw }
            return xp.resolveName(raw)
        }
        for event in ledgerEvents.sorted(by: { $0.seq < $1.seq }) where resolvedActor(event.actor) == character.id {
            guard let value = EvidenceLedger.awardValue(forEvent: event, config: config, xp: xp) else { continue }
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

