import Foundation

// MARK: - Per-model generation throughput, sampled from the oMLX usage report

/// One model's token generation throughput, sampled from `tob omlx status --json`
/// (`usage.models[]` inside the `OmlxUsage` the command prints).
public struct TobModelDps: Codable, Sendable, Equatable {
    public let modelId: String?
    public let generationTps: Double?
    public let prefillTps: Double?
    public let requests: Int?
    public let promptTokens: Double?
    public let completionTokens: Double?

    public init(
        modelId: String?,
        generationTps: Double?,
        prefillTps: Double?,
        requests: Int?,
        promptTokens: Double?,
        completionTokens: Double?
    ) {
        self.modelId = modelId
        self.generationTps = generationTps
        self.prefillTps = prefillTps
        self.requests = requests
        self.promptTokens = promptTokens
        self.completionTokens = completionTokens
    }

    public init(from model: OmlxUsageModel) {
        self.modelId = model.modelId
        self.generationTps = model.generationTps
        self.prefillTps = model.prefillTps
        self.requests = model.requests
        self.promptTokens = model.promptTokens
        self.completionTokens = model.completionTokens
    }
}

/// Sample one model's generation throughput out of an oMLX usage model entry.
public func tobModelDps(from model: OmlxUsageModel) -> TobModelDps {
    TobModelDps(from: model)
}

// MARK: - Party DPS aggregation

/// One live seat's contribution to the party generation rate.
public struct PartySeatDps: Codable, Sendable, Equatable {
    public let terminal: String
    public let name: String
    public let model: String?
    public let tokPerSecond: Double?

    public init(terminal: String, name: String, model: String?, tokPerSecond: Double?) {
        self.terminal = terminal
        self.name = name
        self.model = model
        self.tokPerSecond = tokPerSecond
    }
}

/// One character's average generation tok/s, session and lifetime.
public struct CharacterDps: Codable, Sendable, Equatable {
    public let name: String
    public let sessionAverageTps: Double?
    public let lifetimeAverageTps: Double?
    public let samples: Int

    public init(name: String, sessionAverageTps: Double?, lifetimeAverageTps: Double?, samples: Int) {
        self.name = name
        self.sessionAverageTps = sessionAverageTps
        self.lifetimeAverageTps = lifetimeAverageTps
        self.samples = samples
    }
}

/// The party generation report: combined generation tok/s of the live seats plus
/// the per-character averages.
public struct PartyDps: Codable, Sendable, Equatable {
    public let partyId: String?
    public let seats: [PartySeatDps]
    public let combinedGenerationTps: Double
    public let perCharacter: [String: CharacterDps]

    public init(
        partyId: String?,
        seats: [PartySeatDps],
        combinedGenerationTps: Double,
        perCharacter: [String: CharacterDps]
    ) {
        self.partyId = partyId
        self.seats = seats
        self.combinedGenerationTps = combinedGenerationTps
        self.perCharacter = perCharacter
    }
}

/// The `tob agent status` report: the `dps` object the command renders.
public struct PartyStatusReport: Codable, Sendable {
    public let dps: PartyDps

    public init(dps: PartyDps) {
        self.dps = dps
    }
}

/// Aggregate the party's generation rate from live agent samples, weighting by
/// active seats (a seat that is not generating contributes nothing).
public func partyDps(
    seats: [AgentSample],
    models: [String: TobModelDps] = [:]
) -> PartyDps {
    let filled = fillUnknownTps(seats: seats, models: models)
    var liveSeats: [PartySeatDps] = []
    var combinedGenerationTps = 0.0
    for sample in filled {
        guard let tokPerSecond = sample.tokPerSecond, tokPerSecond > 0 else { continue }
        combinedGenerationTps += tokPerSecond
        liveSeats.append(
            PartySeatDps(
                terminal: sample.terminal,
                name: sample.name,
                model: sample.model,
                tokPerSecond: tokPerSecond
            )
        )
    }
    var grouped: [String: [AgentSample]] = [:]
    for sample in filled where (sample.tokPerSecond ?? 0) > 0 {
        grouped[sample.name, default: []].append(sample)
    }
    var perCharacter: [String: CharacterDps] = [:]
    for name in grouped.keys.sorted() {
        let samples = grouped[name] ?? []
        let values = samples.compactMap { $0.tokPerSecond }
        let mean = values.reduce(0) { $0 + $1 } / Double(max(1, values.count))
        perCharacter[name] = CharacterDps(
            name: name,
            sessionAverageTps: mean,
            lifetimeAverageTps: nil,
            samples: samples.count
        )
    }
    return PartyDps(
        partyId: nil,
        seats: liveSeats,
        combinedGenerationTps: combinedGenerationTps,
        perCharacter: perCharacter
    )
}

/// Fill unknown generation tok/s for seats that are actively working but whose
/// status line did not yield a tok/s, using the per-model oMLX generation
/// throughput. Only fills when the seat's tokPerSecond is nil and its activity
/// state is "working"; a parsed zero (an idle seat) is never filled, so an idle
/// seat cannot inflate the party DPS.
public func fillUnknownTps(
    seats: [AgentSample],
    models: [String: TobModelDps]
) -> [AgentSample] {
    var result = seats
    for (index, sample) in result.enumerated() {
        // Fail closed: only fill when the seat's activity state is known and is
        // "working"; a missing (nil) state never fills, so an idle or blocked seat
        // cannot inherit the model's daily-average generation tok/s.
        guard sample.status == "working" else { continue }
        if sample.tokPerSecond != nil { continue }
        let modelKey = sample.model ?? sample.name
        guard let dps = models[modelKey], let generationTps = dps.generationTps, generationTps > 0 else { continue }
        result[index] = AgentSample(
            terminal: sample.terminal,
            name: sample.name,
            template: sample.template,
            model: sample.model,
            tokPerSecond: generationTps,
            tokens: sample.tokens,
            gpuPercent: sample.gpuPercent,
            status: sample.status,
            contextPercent: sample.contextPercent
        )
    }
    return result
}

// MARK: - Rendering

/// The text one-line report for `tob agent status`.
public func renderPartyDps(_ report: PartyStatusReport) -> String {
    let dps = report.dps
    var lines: [String] = []
    let combined = formatTps(dps.combinedGenerationTps)
    lines.append("party DPS: \(combined) tok/s combined generation across \(dps.seats.count) live seat(s)")
    for (name, character) in dps.perCharacter.sorted(by: { $0.key < $1.key }) {
        let session = character.sessionAverageTps.map { formatTps($0) } ?? "n/a"
        let lifetime = character.lifetimeAverageTps.map { formatTps($0) } ?? "n/a"
        lines.append(
            "  \(name): \(session) tok/s (session) / \(lifetime) tok/s (lifetime) over \(character.samples) sample(s)"
        )
    }
    return lines.joined(separator: "\n")
}

/// The `--json` report for `tob agent status`: the `dps` object.
public func renderPartyDpsJSON(_ report: PartyStatusReport) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(report)
    guard let printed = String(data: data, encoding: .utf8) else { throw PartyDpsError.encoding }
    return printed
}

public enum PartyDpsError: Error {
    case encoding
    case hcUnavailable(String)
}
