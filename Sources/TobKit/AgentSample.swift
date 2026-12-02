import Foundation

// MARK: - Agent sample, from a live Herdr terminal status line

/// One live agent seat: what a Herdr terminal's status line says its model is doing.
///
/// Stage A of the party-status panel: scraped from a live `hc read` status line
/// (for example `working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]` or
/// `flint 40B (oMLX, oQ4e, 256k) 129k (U 15k + R 115k) | 3.4k | 96.5% GPU`) into the
/// typed fields the party panel and the DPS aggregation read: terminal name, template,
/// model, generation tok/s, tokens in use, context percent and the activity state.
public struct AgentSample: Codable, Sendable, Equatable {
    public let terminal: String
    public let name: String
    public let template: String?
    public let model: String?
    public let tokPerSecond: Double?
    public let tokens: Int?
    public let gpuPercent: Double?
    public var status: String?
    public let contextPercent: Double?

    public init(
        terminal: String,
        name: String,
        template: String? = nil,
        model: String? = nil,
        tokPerSecond: Double? = nil,
        tokens: Int? = nil,
        gpuPercent: Double? = nil,
        status: String? = nil,
        contextPercent: Double? = nil
    ) {
        self.terminal = terminal
        self.name = name
        self.template = template
        self.model = model
        self.tokPerSecond = tokPerSecond
        self.tokens = tokens
        self.gpuPercent = gpuPercent
        self.status = status
        self.contextPercent = contextPercent
    }
}

// MARK: - Sampler

/// Scrapes a live Herdr terminal status line into a typed [`AgentSample`].
///
/// The status line format varies between seats (`working 16m 0s · ~15 tok/s   [7.1% ·
/// 19k/262k]`, `idle · ~0 tok/s`, `flint 40B (oMLX, oQ4e, 256k) 129k (U 15k + R 115k) |
/// 3.4k | 96.5% GPU`), so the scraper parses ONLY what matches a known shape and
/// returns nil honestly when a line matches nothing it scrapes. It never guesses.
public enum AgentSampleParser {
    /// The activity states a live Herdr status line can lead with. Only these are
    /// scraped; any other leading token is not scraped.
    private static let knownStates = ["working", "idle", "blocked", "done", "stalled"]

    /// The generation tok/s out of a live `hc read` status line
    /// (e.g. `working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]` -> 15).
    public static func tokPerSecond(fromStatusLine text: String) -> Double? {
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            let ascii = character.asciiValue ?? 0
            if ascii == 126, text.distance(from: index, to: text.endIndex) > 1 {
                let cursor = text.index(after: index)
                var end = cursor
                while end < text.endIndex {
                    let next = text[end]
                    let value = next.asciiValue ?? 0
                    if (value >= 48 && value <= 57) || value == 46 {
                        end = text.index(after: end)
                    } else {
                        break
                    }
                }
                if end > cursor, let value = Double(String(text[cursor..<end])) {
                    // Anchor on the unit: a bare "~2" in "retry in ~2m" is not
                    // a generation rate (review finding 2, party-status wave).
                    let unit = text[end...].prefix(while: { $0 == " " || $0 == "t" || $0 == "o" || $0 == "k" || $0 == "/" || $0 == "s" })
                    if unit.hasPrefix(" tok/s") || unit.hasPrefix("tok/s") {
                        return value
                    }
                }
            }
            index = text.index(after: index)
        }
        return nil
    }

    /// The context percent out of a live status line (`[7.1% · 19k/262k]` -> 7.1).
    public static func contextPercent(fromStatusLine text: String) -> Double? {
        guard let bracketStart = text.firstIndex(of: "["),
              let bracketEndRange = text.range(of: "]"),
              bracketEndRange.lowerBound > bracketStart else { return nil }
        let inside = String(text[text.index(after: bracketStart)..<bracketEndRange.lowerBound])
        guard let percentMarker = inside.firstIndex(of: "%") else { return nil }
        let percentText = String(inside[..<percentMarker]).trimmingCharacters(in: .whitespaces)
        return Double(percentText)
    }

    /// The context tokens in use out of a live status line (`19k` -> 19).
    public static func contextTokens(fromStatusLine text: String) -> Int? {
        guard let bracketStart = text.firstIndex(of: "["),
              let bracketEndRange = text.range(of: "]"),
              bracketEndRange.lowerBound > bracketStart else { return nil }
        let inside = String(text[text.index(after: bracketStart)..<bracketEndRange.lowerBound])
        guard let slash = inside.firstIndex(of: "/") else { return nil }
        let used = String(inside[..<slash])
        let pieces = used.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        guard let last = pieces.last else { return nil }
        let tokenDigits = last.prefix { character -> Bool in
            let ascii = character.asciiValue ?? 0
            return (ascii >= 48 && ascii <= 57) || ascii == 46
        }
        // The k multiplier is part of the figure: 19k is 19000 tokens, not 19
        // (review finding 3, party-status wave).
        let multiplier: Double = last.lowercased().hasSuffix("k") ? 1000 : 1
        return Int((Double(String(tokenDigits)) ?? 0) * multiplier)
    }

    /// The GPU percent out of a live status line (`96.5% GPU` -> 96.5). The GPU meter is
    /// the percent that names its unit; the context meter is bracketed and never read
    /// here.
    public static func gpuPercent(fromStatusLine text: String) -> Double? {
        guard let percentMarker = text.firstIndex(of: "%"),
              let unitRange = text.range(of: "GPU"),
              unitRange.lowerBound > percentMarker else { return nil }
        return numberBefore(text, at: percentMarker)
    }

    /// The number immediately before a character index, as a Double (the meter value
    /// such as `96.5` before the `%`).
    private static func numberBefore(_ text: String, at index: String.Index) -> Double? {
        var end = index
        while end > text.startIndex {
            let previous = text.index(before: end)
            let ascii = text[previous].asciiValue ?? 0
            if (ascii >= 48 && ascii <= 57) || ascii == 46 {
                end = previous
            } else {
                break
            }
        }
        guard end < index else { return nil }
        return Double(String(text[end..<index]))
    }

    /// The activity state a live status line leads with, or nil when the line leads
    /// with something the sampler does not scrape.
    private static func state(fromStatusLine text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstWord = trimmed
            .split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false)
            .map(String.init)
            .first ?? ""
        let lowered = firstWord.lowercased()
        return knownStates.contains(lowered) ? lowered : nil
    }

    /// Scrape a live `hc read` status line into a typed [`AgentSample`]. Returns nil
    /// when the line matches nothing the sampler scrapes; it never guesses.
    public static func agentSample(
        fromStatusLine text: String,
        terminal: String,
        name: String,
        template: String? = nil,
        model: String? = nil
    ) -> AgentSample? {
        let state = Self.state(fromStatusLine: text)
        let tokPerSecond = Self.tokPerSecond(fromStatusLine: text)
        let contextPercent = Self.contextPercent(fromStatusLine: text)
        let tokens = Self.contextTokens(fromStatusLine: text)
        let gpuPercent = Self.gpuPercent(fromStatusLine: text)
        guard state != nil || tokPerSecond != nil || contextPercent != nil || gpuPercent != nil else {
            return nil
        }
        return AgentSample(
            terminal: terminal,
            name: name,
            template: template,
            model: model,
            tokPerSecond: tokPerSecond,
            tokens: tokens,
            gpuPercent: gpuPercent,
            status: state,
            contextPercent: contextPercent
        )
    }
}

// MARK: - Agent sampling

/// Samples the live agent seats off the Herdr terminals via `hc ls` plus one
/// `hc read` per live terminal, and parses each status line into an AgentSample.
public struct AgentSampler {
    public let client: HcClient
    public let take: @Sendable ([String]) throws -> Shell.Result

    public init(client: HcClient = HcClient(executable: ProcessInfo.processInfo.environment["TOB_HC"] ?? "hc")) {
        self.client = client
        self.take = { arguments in try client.run(arguments) }
    }

    public init(take: @Sendable @escaping ([String]) throws -> Shell.Result) {
        self.client = HcClient(executable: ProcessInfo.processInfo.environment["TOB_HC"] ?? "hc")
        self.take = take
    }

    public func liveSamples() async throws -> [AgentSample] {
        let listing = try take(["ls"])
        guard listing.exitCode == 0 else {
            // An unhealthy `hc ls` is a failure (TOB-6), not an empty party:
            // surface hc's own stderr and fail the command non-zero.
            let detail = listing.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            throw PartyDpsError.hcUnavailable("hc ls failed (exit \(listing.exitCode))" + (detail.isEmpty ? "" : ": \(detail)"))
        }
        guard let data = listing.standardOutput.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let terminals = object["terminals"] as? [[String: Any]] else {
            throw PartyDpsError.hcUnavailable("hc ls output was not a terminal listing")
        }
        var samples: [AgentSample] = []
        for entry in terminals {
            let status = entry["status"]
            var state = "working"
            if let stateValue = (status as? [String: Any])?["state"] as? String {
                state = stateValue
            }
            if let stateValue = status as? String { state = stateValue }
            // `hc ls` emits state:"live" and status:"working" — the activity
            // state is `status`; `state` is the liveness. Only skip dead ones.
            if let stateValue = entry["state"] as? String, stateValue == "finished" { continue }
            guard ["working", "idle", "blocked"].contains(state) else { continue }
            let terminal = entry["address"] as? String ?? entry["terminal"] as? String ?? "?"
            let name = (entry["name"] as? String) ?? (entry["agent"] as? String) ?? "?"
            let template = entry["template"] as? String
            let model = entry["model"] as? String
            let read = try take(["read", terminal])
            let sample = AgentSampleParser.agentSample(
                fromStatusLine: read.standardOutput,
                terminal: terminal,
                name: name,
                template: template,
                model: model
            ) ?? AgentSample(
                terminal: terminal,
                name: name,
                template: template,
                model: model,
                tokPerSecond: nil,
                tokens: nil,
                gpuPercent: nil,
                status: state
            )
            samples.append(sample)
        }
        return samples
    }
}
