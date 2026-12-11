// XpSources: Leif's XP change (2026-12-10) — the operator-tweakable XP
// weights in `~/.config/tob/xp.toml` (REQ-core-38). Four sources (requests,
// tokens-per-second, confidence, tob-use) plus a `[names]` alias map applied
// when reading the ledger and the scorecard files. A missing file means the
// shipped defaults; an unknown source name is a plain error. XP stays
// display-only (REQ-core-38): these weights shape what the panel shows and
// what usage rows are valued at, never what a command does.

import Foundation

/// The four weighted XP sources and the name map (REQ-core-38).
public struct XpSourcesConfig: Sendable, Equatable {
    /// `[sources.requests]`: oMLX requests attributed to one seat's model id.
    public struct Requests: Sendable, Equatable {
        public var xpPer: Int
        public var dailyCap: Int
        public static let `default` = Requests(xpPer: 1, dailyCap: 200)
    }

    /// `[sources.tokens_per_second]`: the seat's own session generation rate.
    public struct TokensPerSecond: Sendable, Equatable {
        public var xpPer10: Int
        public var capPerTurn: Int
        public static let `default` = TokensPerSecond(xpPer10: 1, capPerTurn: 20)
    }

    /// `[sources.confidence]`: the change-confidence scaling of witnessed
    /// change awards — the multiplier runs from `floor` (a real attempt) to 1
    /// (full award), reaching full at `fullAt`.
    public struct Confidence: Sendable, Equatable {
        public var floor: Double
        public var fullAt: Double
        public static let `default` = Confidence(floor: 0.25, fullAt: 0.90)
    }

    /// `[sources.tob_use]`: the usage-XP award and daily cap (REQ-core-41).
    /// Leif, 2026-12-11 (message 9632): "I think we should just like unlock
    /// it. I mean, if the agent's working like 24 7, why would we lock it at a
    /// certain amount to discourage its, you know, use?" — the shipped default
    /// cap is 0 = NO daily cap; an operator can still set one.
    public struct TobUse: Sendable, Equatable {
        public var xpPerCommand: Int
        public var dailyCap: Int
        public static let `default` = TobUse(xpPerCommand: 2, dailyCap: 0)
    }

    public var requests: Requests
    public var tokensPerSecond: TokensPerSecond
    public var confidence: Confidence
    public var tobUse: TobUse
    /// `[names]`: alias → seat id. Applied when reading the ledger and the
    /// scorecard files; the shipped defaults alias qwen38 → qwen4 and
    /// flint → bonsai; an explicit `[names]` table replaces the map.
    public var names: [String: String]
    /// Whether an explicit `[names]` table was seen while parsing (it
    /// replaces the shipped map instead of merging with it).
    var namesReset: Bool

    public init(
        requests: Requests = .default,
        tokensPerSecond: TokensPerSecond = .default,
        confidence: Confidence = .default,
        tobUse: TobUse = .default,
        names: [String: String] = [:]
    ) {
        self.requests = requests
        self.tokensPerSecond = tokensPerSecond
        self.confidence = confidence
        self.tobUse = tobUse
        self.names = names
        self.namesReset = false
    }

    /// The shipped defaults: the weights Leif's message named, the same usage
    /// award the binary has always paid, and his name map (a `qwen38` ledger
    /// row or `flint-scores.jsonl` file pays qwen4 / bonsai respectively).
    public static var `default`: XpSourcesConfig {
        var config = XpSourcesConfig()
        config.names = ["qwen38": "qwen4", "flint": "bonsai"]
        return config
    }

    /// The multiplier for one witnessed change award given the change's
    /// recorded confidence `c` (0–1): `floor` at 0, full (1.0) at `fullAt`,
    /// linear between, clamped both ends. An event with no recorded
    /// confidence never reaches this function (it keeps the full award).
    public func confidenceMultiplier(forConfidence c: Double) -> Double {
        let clamped = min(max(c, 0), 1)
        let fraction = min(clamped / max(confidence.fullAt, 0.000001), 1)
        return min(max(confidence.floor + (1 - confidence.floor) * fraction, 0), 1)
    }

    /// Resolve one evidence name (a ledger actor or a scorecard filename stem)
    /// through the `[names]` map. Case-insensitive on the alias; an unknown
    /// name passes through unchanged. The shipped defaults alias qwen38 →
    /// qwen4 and flint → bonsai; an explicit `[names]` table in xp.toml
    /// replaces the map (an empty one means today's names only).
    public func resolveName(_ id: String) -> String {
        if let mapped = names[id.lowercased()] { return mapped }
        return id
    }

    // MARK: loading

    /// The xp.toml path: `<config home>/xp.toml` (TOB_CONFIG_HOME honored via
    /// the seats config home).
    public static func fileURL(env: [String: String]) -> URL {
        SeatsConfig.configHome(in: env).appendingPathComponent("xp.toml", isDirectory: false)
    }

    /// Load xp.toml: a missing file means the shipped defaults; a malformed
    /// line, an unknown source name or a bad value is a plain error naming it.
    public static func load(env: [String: String]) throws -> XpSourcesConfig {
        let url = fileURL(env: env)
        guard FileManager.default.fileExists(atPath: url.path) else { return .default }
        let content: String
        do {
            content = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw XpSourcesError.unreadable(url.path)
        }
        return try parse(content, path: url.path)
    }

    /// Parse the TOML subset SeatsConfig uses: `[dotted.tables]` and
    /// `key = value` lines, `#` comments, quoted or bare values.
    public static func parse(_ content: String, path: String) throws -> XpSourcesConfig {
        var config = XpSourcesConfig.default
        var current = ""
        for (index, rawLine) in content.components(separatedBy: .newlines).enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast())
                let parts = inner.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                current = parts.joined(separator: "/")
                let known = ["sources/requests", "sources/tokens_per_second", "sources/confidence", "sources/tob_use", "names"]
                if current != "names" && !known.contains(current) {
                    throw XpSourcesError.unknownSource(path, inner, index + 1)
                }
                // An explicit [names] table REPLACES the shipped map the moment
                // the header is seen — a bare `[names]` with no entries means
                // today's names only, never a merge with the shipped aliases.
                if current == "names" && !config.namesReset {
                    config.names = [:]
                    config.namesReset = true
                }
                continue
            }
            guard let eq = line.firstIndex(of: "=") else {
                throw XpSourcesError.badLine(path, index + 1, line)
            }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
                value = String(value.dropFirst().dropLast())
            }
            switch current {
            case "sources/requests":
                switch key {
                case "xp_per": config.requests.xpPer = try intValue(value, path: path, line: index + 1, key: "sources.requests.\(key)")
                case "daily_cap": config.requests.dailyCap = try intValue(value, path: path, line: index + 1, key: "sources.requests.\(key)")
                default: throw XpSourcesError.badLine(path, index + 1, "\(key) = \(value) (unknown key in [sources.requests])")
                }
            case "sources/tokens_per_second":
                switch key {
                case "xp_per_10": config.tokensPerSecond.xpPer10 = try intValue(value, path: path, line: index + 1, key: "sources.tokens_per_second.\(key)")
                case "cap_per_turn": config.tokensPerSecond.capPerTurn = try intValue(value, path: path, line: index + 1, key: "sources.tokens_per_second.\(key)")
                default: throw XpSourcesError.badLine(path, index + 1, "\(key) = \(value) (unknown key in [sources.tokens_per_second])")
                }
            case "sources/confidence":
                switch key {
                case "floor": config.confidence.floor = try doubleValue(value, path: path, line: index + 1, key: "sources.confidence.\(key)")
                case "full_at": config.confidence.fullAt = try doubleValue(value, path: path, line: index + 1, key: "sources.confidence.\(key)")
                default: throw XpSourcesError.badLine(path, index + 1, "\(key) = \(value) (unknown key in [sources.confidence])")
                }
            case "sources/tob_use":
                switch key {
                case "xp_per_command": config.tobUse.xpPerCommand = try intValue(value, path: path, line: index + 1, key: "sources.tob_use.\(key)")
                case "daily_cap": config.tobUse.dailyCap = try intValue(value, path: path, line: index + 1, key: "sources.tob_use.\(key)")
                default: throw XpSourcesError.badLine(path, index + 1, "\(key) = \(value) (unknown key in [sources.tob_use])")
                }
            case "names":
                // Entries are arbitrary alias → seat pairs: the map is config,
                // not a fixed vocabulary. Lowercased alias keys; the target
                // keeps its case. (The map itself was reset when the [names]
                // header was seen.)
                config.names[key.lowercased()] = value
            default:
                // A key line before any table header: not a valid xp.toml.
                throw XpSourcesError.badLine(path, index + 1, line)
            }
        }
        guard config.confidence.floor >= 0, config.confidence.floor <= 1,
              config.confidence.fullAt >= 0, config.confidence.fullAt <= 1,
              config.confidence.floor <= config.confidence.fullAt else {
            throw XpSourcesError.badConfidence(path, config.confidence.floor, config.confidence.fullAt)
        }
        return config
    }

    private static func intValue(_ value: String, path: String, line: Int, key: String) throws -> Int {
        guard let parsed = Int(value), parsed >= 0 else {
            throw XpSourcesError.badValue(path, line, "\(key) = \(value) (expected a non-negative integer)")
        }
        return parsed
    }

    private static func doubleValue(_ value: String, path: String, line: Int, key: String) throws -> Double {
        guard let parsed = Double(value) else {
            throw XpSourcesError.badValue(path, line, "\(key) = \(value) (expected a number)")
        }
        return parsed
    }
}

/// The plain xp.toml errors (REQ-core-38): each names the file and what was
/// wrong, never a silent fallback.
public enum XpSourcesError: Error, CustomStringConvertible, Sendable, Equatable {
    case unreadable(String)
    case unknownSource(String, String, Int)
    case badLine(String, Int, String)
    case badValue(String, Int, String)
    case badConfidence(String, Double, Double)

    public var description: String {
        switch self {
        case .unreadable(let path):
            return "xp sources unreadable at \(path) (check the file is TOML, or delete it for the defaults)"
        case .unknownSource(let path, let name, let line):
            return "xp sources: unknown source [\(name)] at \(path):\(line) (known sources: requests, tokens_per_second, confidence, tob_use)"
        case .badLine(let path, let line, let text):
            return "xp sources: bad line at \(path):\(line): \(text)"
        case .badValue(let path, let line, let text):
            return "xp sources: bad value at \(path):\(line): \(text)"
        case .badConfidence(let path, let floor, let fullAt):
            return "xp sources: bad [sources.confidence] at \(path): floor \(floor) and full_at \(fullAt) must satisfy 0 ≤ floor ≤ full_at ≤ 1"
        }
    }
}

/// One runtime XP source's contribution for one character: the xp it paid,
/// and the provenance naming where the number came from (REQ-core-38: the
/// panel still names where each number came from).
public struct XpSourceBar: Sendable, Equatable, Codable {
    /// One of: "requests", "tokens_per_second", "confidence", "tob_use".
    public let name: String
    /// The xp this source paid (0 when the source paid nothing or was down).
    public let xp: Int
    /// The human provenance: the number's origin ("oMLX usage today (12 requests, model …)").
    public let detail: String

    public init(name: String, xp: Int, detail: String) {
        self.name = name
        self.xp = xp
        self.detail = detail
    }
}

/// The runtime (non-ledger) XP for one character: requests and
/// tokens-per-second pay through the panel and never write the ledger; the
/// confidence and tob-use bars are views over the ledger awards already in
/// the evidence total.
public struct CharacterRuntimeSources: Sendable, Equatable {
    public let bars: [XpSourceBar]
    /// The xp the runtime sources paid (requests + tokens-per-second); the
    /// confidence and tob-use bars ride inside the evidence total already.
    public let xp: Int

    public init(bars: [XpSourceBar], xp: Int) {
        self.bars = bars
        self.xp = xp
    }
}
