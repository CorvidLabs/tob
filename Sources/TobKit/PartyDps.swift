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

// MARK: - Agent sample, from a live Herdr terminal status line

/// One live agent seat: what a Herdr terminal's status line says its model is doing.
public struct AgentSample: Codable, Sendable, Equatable {
    public let terminal: String
    public let name: String
    public let template: String?
    public let model: String?
    public let tokPerSecond: Double?
    public let tokens: Int?
    public let gpuPercent: Double?
    public var status: String?
    /// The session's working directory (the `cwd` `hc ls` reports): the input
    /// of the per-session tok/s sample (PiSessionUsageSampler over the pi
    /// session JSONL the session drives).
    public let cwd: String?

    /// The terminal's creation time (`hc ls` `created_ms`, milliseconds since
    /// epoch): the per-terminal session selector's anchor — the pi session a
    /// terminal drives starts nearest the terminal's creation (±5s skew) or,
    /// beyond +5s, is the earliest later one.
    public let createdMs: Int?
    /// The program the terminal runs (`hc ls` `agent`): only a `pi` terminal
    /// drives a pi session JSONL — a zsh or grok terminal has none, and
    /// sampling it would borrow another terminal's rate (q-3 finding 3).
    public let agentKind: String?

    public init(
        terminal: String,
        name: String,
        template: String? = nil,
        model: String? = nil,
        tokPerSecond: Double? = nil,
        tokens: Int? = nil,
        gpuPercent: Double? = nil,
        status: String? = nil,
        cwd: String? = nil,
        createdMs: Int? = nil,
        agentKind: String? = nil
    ) {
        self.terminal = terminal
        self.name = name
        self.template = template
        self.model = model
        self.tokPerSecond = tokPerSecond
        self.tokens = tokens
        self.gpuPercent = gpuPercent
        self.status = status
        self.cwd = cwd
        self.createdMs = createdMs
        self.agentKind = agentKind
    }
}

/// Parses the tok/s field out of a live `hc read` status line
/// (e.g. `working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]`).
public enum AgentSampleParser {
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
                    return value
                }
            }
            index = text.index(after: index)
        }
        return nil
    }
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

/// One live seat in the unified party view (REQ-core-54): its name, which
/// backend owns it (herdr or rune), its activity state, and the session's
/// own generation tok/s — sampled from the pi session record the seat
/// drives (PiSessionUsageSampler), never from an oMLX machine-wide counter;
/// nil when the session has no rate yet (the renderer prints the missing
/// marker, never a guess).
public struct PartySeat: Codable, Sendable, Equatable {
    public let name: String
    public let backend: String
    public let state: String
    public let tokPerSecond: Double?

    public init(name: String, backend: String, state: String, tokPerSecond: Double?) {
        self.name = name
        self.backend = backend
        self.state = state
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
            status: sample.status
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

/// Samples the live agent seats off the Herdr terminals via `hc ls` plus one
/// `hc read` per live terminal, and parses each status line into an AgentSample.
/// Every hc call is bounded by `perCallTimeout` (30 s): a wedged hc binary must
/// surface as an honest `hcUnavailable` note (the party table degrades), never
/// hang the read-only command that sampled it.
public struct AgentSampler {
    public let client: HcClient
    public let take: @Sendable ([String]) throws -> Shell.Result

    public init(client: HcClient = HcClient(executable: TobKit().hcBinary)) {
        self.client = client
        self.take = { arguments in try client.run(arguments, timeout: AgentSampler.perCallTimeout) }
    }

    public init(take: @Sendable @escaping ([String]) throws -> Shell.Result) {
        self.client = HcClient(executable: TobKit().hcBinary)
        self.take = take
    }

    /// The bound for one `hc ls` / `hc read` call: comfortably above a healthy
    /// round trip, far below a wedged suite. `Shell.run` throws
    /// `ShellError.timedOut` past it; `liveSamples` maps that to
    /// `hcUnavailable` so the panel degrades with a note instead of hanging.
    public static let perCallTimeout: TimeInterval = 30

    public func liveSamples() async throws -> [AgentSample] {
        let listing: Shell.Result
        do {
            listing = try take(["ls"])
        } catch ShellError.timedOut(let executable, let seconds) {
            throw PartyDpsError.hcUnavailable("hc ls timed out after \(Int(seconds))s (wedged \(executable)?)")
        }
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
            let agentKind = entry["agent"] as? String
            // Only a pi terminal drives a pi session JSONL; sampling anything
            // else borrows another terminal's rate (q-3 finding 3). The row
            // still renders — its tok/s is the missing marker.
            var createdMs: Int? = nil
            if agentKind == "pi" {
                // `hc ls` does not carry created_ms; `hc get` does. The
                // per-terminal session selector needs that anchor.
                if let fetched = try? take(["get", terminal, "--json"]),
                   fetched.exitCode == 0,
                   let object = try? JSONSerialization.jsonObject(with: Data(fetched.standardOutput.utf8)) as? [String: Any] {
                    createdMs = (object["created_ms"] as? NSNumber)?.intValue
                }
            }
            guard agentKind == "pi" else {
                samples.append(
                    AgentSample(
                        terminal: terminal, name: name,
                        template: entry["template"] as? String,
                        model: entry["model"] as? String,
                        tokPerSecond: nil, tokens: nil, gpuPercent: nil,
                        status: state, cwd: entry["cwd"] as? String,
                        createdMs: createdMs, agentKind: agentKind
                    )
                )
                continue
            }
            let read: Shell.Result
            do {
                read = try take(["read", terminal])
            } catch ShellError.timedOut(let executable, let seconds) {
                throw PartyDpsError.hcUnavailable("hc read \(terminal) timed out after \(Int(seconds))s (wedged \(executable)?)")
            }
            let tokPerSecond = AgentSampleParser.tokPerSecond(fromStatusLine: read.standardOutput)
            samples.append(
                AgentSample(
                    terminal: terminal,
                    name: name,
                    template: entry["template"] as? String,
                    model: entry["model"] as? String,
                    tokPerSecond: tokPerSecond,
                    tokens: nil,
                    gpuPercent: nil,
                    status: state,
                    cwd: entry["cwd"] as? String,
                    createdMs: createdMs,
                    agentKind: agentKind
                )
            )
        }
        return samples
    }
}

// MARK: - the unified party view (REQ-core-54)

/**
 The unified party view: one row per live seat across both backends. The
 herdr rows come from the existing `hc ls` sampling; the rune rows come from
 the daemon's rune sessions. Every row's tok/s is sampled from the session's
 own pi session record (PiSessionUsageSampler) — never from the oMLX
 machine-wide counter — and a session with no rate yet is nil: the renderer
 prints the missing marker, never a guess.
 */

/// Merge the herdr samples and the daemon rune statuses into one party table
/// (REQ-core-54): name, backend, state, tok/s.
public func partySeats(
    herdr: [AgentSample],
    rune: [DaemonRuneStatus],
    env: [String: String]
) -> [PartySeat] {
    var seats: [PartySeat] = []
    for sample in herdr {
        // The honest skip (q-3 finding 3): a terminal that runs no pi process
        // (zsh, grok, …) has no pi session — sampling its cwd would borrow
        // another terminal's rate, so its tok/s is the missing marker. Only
        // rows with no agent kind (synthetic/rune-derived rows) still sample.
        if let kind = sample.agentKind, kind != "pi" {
            seats.append(
                PartySeat(name: sample.name, backend: "herdr", state: sample.status ?? "unknown", tokPerSecond: nil)
            )
            continue
        }
        let anchor = sample.createdMs.map { Date(timeIntervalSince1970: Double($0) / 1000) }
        let tps = sessionTps(cwd: sample.cwd, startedAt: anchor, env: env, anchor: anchor)
        seats.append(
            PartySeat(name: sample.name, backend: "herdr", state: sample.status ?? "unknown", tokPerSecond: tps)
        )
    }
    for status in rune {
        let tps = sessionTps(cwd: status.cwd, startedAt: status.startedAt, env: env)
        seats.append(PartySeat(name: status.name, backend: "rune", state: status.state, tokPerSecond: tps))
    }
    return seats
}

/// The tok/s of the session a seat drives: the session's own pi session
/// record (PiSessionUsageSampler), sampled over the session's lifetime. The
/// rune rows carry the daemon's spawn time (the session's start); the herdr
/// rows have no start, so the session's record is the newest session file in
/// the session's cwd slug directory (a live session is the newest writer in
/// its cwd). A missing session file, an unreadable record, or a record with no
/// generation time is nil — the missing marker, never a guess.
private func sessionTps(cwd: String?, startedAt: Date?, env: [String: String], anchor: Date? = nil) -> Double? {
    guard let cwd, !cwd.isEmpty else { return nil }
    let cwdURL = URL(fileURLWithPath: cwd, isDirectory: true)
    let since = startedAt ?? Date(timeIntervalSince1970: 0)
    // Per-terminal selection (q-3 finding 3): terminals that SHARE a cwd
    // share the slug directory, and "newest file" gave every one of them the
    // same borrowed rate. When the terminal's creation time is known, the
    // session it drives is the one whose header start is nearest the anchor
    // within ±5s, else the earliest later one; newest-writer stays the
    // fallback (rune rows, old captures).
    let sessionFile: URL?
    if let anchor {
        sessionFile = PiSessionUsageSampler.sessionStartingClosestAfter(
            cwd: cwdURL,
            anchor: anchor,
            sessionsRoot: PiSessionUsageSampler.sessionsRoot(environment: env)
        ) ?? PiSessionUsageSampler.newestSessionFile(
            cwd: cwdURL,
            after: since,
            sessionsRoot: PiSessionUsageSampler.sessionsRoot(environment: env)
        )
    } else {
        sessionFile = PiSessionUsageSampler.newestSessionFile(
            cwd: cwdURL,
            after: since,
            sessionsRoot: PiSessionUsageSampler.sessionsRoot(environment: env)
        )
    }
    guard let sessionFile else { return nil }
    guard let usage = try? PiSessionUsageSampler.sample(sessionFile: sessionFile, since: since) else { return nil }
    return usage.generationTps
}

/// The party table for `tob agent status` (REQ-core-54's shape, REQ-core-board-4's
/// vocabulary): one row per live seat across both backends (name, backend,
/// state, tok/s). The state cell carries the shared BoardStatus glyph beside
/// the state word — `BoardStatus.agentState` maps the backend's word; the
/// glyph never stands alone and the word never depends on color. A missing
/// rate prints a dash, never a guess. Color tints the state label and only
/// when asked. Pure: the same seats and color request always render to the
/// same bytes.
public func renderPartyTable(_ seats: [PartySeat], color: Bool) -> String {
    var lines: [String] = []
    let herdrCount = seats.filter { $0.backend == "herdr" }.count
    let runeCount = seats.filter { $0.backend == "rune" }.count
    lines.append("party: \(seats.count) live seat(s) (herdr \(herdrCount), rune \(runeCount))")
    lines.append("  name              backend  state    tok/s")
    for seat in seats.sorted(by: { $0.backend < $1.backend || ($0.backend == $1.backend && $0.name < $1.name) }) {
        let rate = seat.tokPerSecond.map { formatTps($0) } ?? "-"
        let status = BoardStatus.agentState(seat.state)
        // The cell is the renderer's own row text for the state word: the
        // glyph beside the label, colored when asked. The padding counts
        // visible Characters (not UTF-16 code units — an astral glyph such
        // as 🟢 is two code units but one Character), and a cell wider than
        // the column keeps its full label — the label carries the meaning,
        // so the row runs wide instead of truncating the word away. Both
        // renders pad by the same count, so the escapes never shift the
        // columns and the two are structurally identical.
        let plainCell = BoardRenderer.render(rows: [BoardRow(label: seat.state, status: status)], color: false)
        let padCount = max(0, 10 - plainCell.count)
        let cell: String
        if color {
            let coloredCell = BoardRenderer.render(rows: [BoardRow(label: seat.state, status: status)], color: true)
            cell = coloredCell + String(repeating: " ", count: padCount)
        } else {
            cell = plainCell + String(repeating: " ", count: padCount)
        }
        lines.append(
            "  \(seat.name.padding(toLength: 16, withPad: " ", startingAt: 0)) "
            + "\(seat.backend.padding(toLength: 8, withPad: " ", startingAt: 0)) "
            + cell
            + " "
            + "\(rate)"
        )
    }
    return lines.joined(separator: "\n")
}

public enum PartyDpsError: Error {
    case encoding
    case hcUnavailable(String)
}
