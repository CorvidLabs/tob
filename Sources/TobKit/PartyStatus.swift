import Foundation

/**
 Party status panel (party-status Stage B): the one-screen box-drawing render
 of a named party — its seats with live state and generation tok/s, the members'
 XP lines, the party generation DPS total, and the quest the party runs.
 */

public enum PartyStatusError: Error, Equatable, CustomStringConvertible {
    case encoding
    case hcUnavailable(String)

    public var description: String {
        switch self {
        case .encoding:
            return "party status: the panel could not be encoded as JSON"
        case .hcUnavailable(let detail):
            return "party status: \(detail)"
        }
    }
}

/// One seat's row on the party status screen: the party seat (the shape's role,
/// the character that fills it, the configured seat behind it) joined to the
/// live state and generation tok/s the sampler read for that seat's terminal.
public struct PartyStatusSeat: Sendable, Equatable, Codable {
    public let role: String
    public let character: String
    public let seat: String
    public let state: String?
    public let model: String?
    public let tokPerSecond: Double?

    public init(
        role: String,
        character: String,
        seat: String,
        state: String?,
        model: String?,
        tokPerSecond: Double?
    ) {
        self.role = role
        self.character = character
        self.seat = seat
        self.state = state
        self.model = model
        self.tokPerSecond = tokPerSecond
    }
}

/// One member's XP line: the character panel's computation (level/xp) rendered
/// as the panel's roster line.
public struct PartyCharacterLine: Sendable, Equatable, Codable {
    public let name: String
    public let level: Int
    public let xp: Int
    public let xpNext: Int

    public init(name: String, level: Int, xp: Int, xpNext: Int) {
        self.name = name
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
    }
}

/// The party status: one party, its seats, the combined generation tok/s, the
/// members' XP lines and the quest the party is running.
public struct PartyStatus: Sendable, Equatable, Codable {
    public let partyId: String
    public let seats: [PartyStatusSeat]
    public let combinedGenerationTps: Double
    public let questId: String?
    public let characters: [PartyCharacterLine]

    public init(
        partyId: String,
        seats: [PartyStatusSeat],
        combinedGenerationTps: Double,
        questId: String?,
        characters: [PartyCharacterLine] = []
    ) {
        self.partyId = partyId
        self.seats = seats
        self.combinedGenerationTps = combinedGenerationTps
        self.questId = questId
        self.characters = characters
    }
}

// MARK: - Party status assembly

/// Resolve a pinned party file's seats onto their live samples into panel rows:
/// the seat's terminal name is the configured seat name by convention, and a
/// missing terminal resolves to an honest idle (never guessed).
public func partyStatusSeats(for file: PartyFile, samples: [AgentSample], roster: [SeatsSeat] = []) -> [PartyStatusSeat] {
    file.seats.map { assignment in
        let sample = samples.first { $0.terminal == assignment.seat }
        let configured = roster.first { $0.name == assignment.seat }
        // A LIVE sample whose status line carries no activity state (GPU-only
        // scrape) is "unknown" — the session exists, the activity is unscrapable.
        // A MISSING sample stays nil: the renderer's nil->idle is honest there
        // (no terminal, nothing running). Review finding 1, party-status wave.
        let liveStateless = sample != nil && sample?.status == nil
        return PartyStatusSeat(
            role: assignment.role,
            character: assignment.character,
            seat: assignment.seat,
            state: liveStateless ? "unknown" : sample?.status,
            model: configured?.model,
            tokPerSecond: sample?.tokPerSecond
        )
    }
}

/// The party status for one pinned party: its seats resolved onto live samples,
/// the combined generation DPS over the party's live seats.
public func partyStatus(file: PartyFile, samples: [AgentSample], roster: [SeatsSeat] = []) -> PartyStatus {
    let seats = partyStatusSeats(for: file, samples: samples, roster: roster)
    var partySamples: [AgentSample] = []
    for seat in seats {
        if let sample = samples.first(where: { $0.terminal == seat.seat }) { partySamples.append(sample) }
    }
    let dps = partyDps(seats: partySamples, models: [:])
    return PartyStatus(partyId: file.name, seats: seats, combinedGenerationTps: dps.combinedGenerationTps, questId: nil, characters: [])
}

// MARK: - Quest

/// The current quest of one party: the open quest whose subquest workers
/// include the party's members (a party is a quest with 2+ distinct assigned
/// workers — design docs/DESIGN-party-layer.md §5.1, §9.4).
public func partyQuestId(members: [Character], questRoot: URL) -> String? {
    let quests: [Quest]
    do { quests = try Quest.listQuests(root: questRoot) } catch { return nil }
    for quest in quests.sorted(by: { $0.id < $1.id }) {
        let subs = (try? Quest.subs(of: quest.id, root: questRoot)) ?? []
        let workers = Set((subs.map { $0.worker }).filter { !$0.isEmpty })
        guard workers.count >= 2 else { continue }
        let membersInQuest = members.filter { member in
            let seat = member.seat ?? ""
            return !seat.isEmpty && workers.contains(seat)
        }
        if !membersInQuest.isEmpty { return quest.id }
    }
    return nil
}

// MARK: - Rendering

/// The one-screen box-drawing party status panel: the party, its seats, the
/// members' XP lines, the combined generation DPS, and the current quest.
public func renderPartyStatus(_ status: PartyStatus) -> String {
    var lines: [String] = ["party status: \(status.partyId)"]
    if !status.seats.isEmpty {
        var seatLines: [String] = []
        for seat in status.seats {
            var line = "\(seat.role) \(seat.character) \(seat.state ?? "idle")"
            if let tokPerSecond = seat.tokPerSecond, tokPerSecond > 0 { line += " \(formatTps(tokPerSecond)) tok/s" }
            seatLines.append(line)
        }
        lines.append("├─ seats   \(seatLines[0])")
        for seatLine in seatLines.dropFirst() { lines.append("│          \(seatLine)") }
    }
    if !status.characters.isEmpty {
        var characterLines: [String] = []
        for character in status.characters.sorted(by: { $0.name < $1.name }) {
            characterLines.append("\(character.name.uppercased()) Lv \(character.level) · \(character.xp)/\(character.xpNext) xp")
        }
        lines.append("├─ xp      \(characterLines[0])")
        for characterLine in characterLines.dropFirst() { lines.append("│          \(characterLine)") }
    }
    var liveSeats = 0
    for seat in status.seats where (seat.tokPerSecond ?? 0) > 0 { liveSeats += 1 }
    lines.append("├─ dps     party DPS: \(formatTps(status.combinedGenerationTps)) tok/s combined generation across \(liveSeats) live seat(s)")
    lines.append("└─ quest   \(status.questId ?? "none")")
    return lines.joined(separator: "\n")
}

/// The `--json` report for `tob party status`: the same data, as sorted-key JSON.
public func renderPartyStatusJSON(_ status: PartyStatus) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(status)
    guard let printed = String(data: data, encoding: .utf8) else { throw PartyStatusError.encoding }
    return printed
}
