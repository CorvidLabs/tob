import Foundation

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
        // The four XP source bars (Leif's XP change, REQ-core-38): requests,
        // tokens-per-second, confidence and tob-use — each bar still names
        // where its number came from. Rendered in the same order the config
        // names the sources; an empty list renders nothing (stored blocks from
        // before the change keep their shape).
        for source in state.xpSources {
            let label: String
            switch source.name {
            case "requests": label = "requests"
            case "tokens_per_second": label = "tok/s"
            case "confidence": label = "confidence"
            case "tob_use": label = "tob-use"
            default: label = source.name
            }
            let line = "xp source  \(label): \(source.xp) xp · \(source.detail)"
            lines.append(ascii ? "+- \(line)" : "├─ \(line)")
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

