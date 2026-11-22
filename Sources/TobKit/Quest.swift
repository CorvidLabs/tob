import Foundation

/**
 * A Tob quest: one goal an agent pursues, plus the subquests that let a single
 * agent reset its context and resume.
 *
 * Records live under `$TOB_QUESTS` (default `~/.tob/quests`), one directory per
 * quest:
 *
 * - `<id>/quest.md` — id, goal, status (`waiting|running|done|blocked`)
 * - `<id>/handoff.md` — a short resume note; `log` appends dated lines to it
 * - `<id>/subquests/<sub>.md` — id, goal, worker (`qwen|flint|none`), status, terminal, result
 *
 * A quest may have many subquests at once; the handoff lists every subquest that
 * is not done. This is a pointer record, not a second ledger: it keeps the quest's
 * own state, and never a copy of an agent's context.
 */
public enum QuestError: Error, Equatable, CustomStringConvertible {
    case unknownQuest(String)
    case unknownSubquest(String)
    case subNotInQuest(String, String)
    case invalidWorker(String)
    case unreadableQuestFile(String)
    case unreadableSubquestFile(String)

    public var description: String {
        switch self {
        case .unknownQuest(let id): return "unknown quest: \(id)"
        case .unknownSubquest(let id): return "unknown subquest: \(id)"
        case .subNotInQuest(let quest, let sub): return "subquest \(sub) is not a sub of quest \(quest)"
        case .invalidWorker(let worker): return "invalid worker: \(worker) (use qwen, flint, or none)"
        case .unreadableQuestFile(let id): return "could not read quest file: \(id)"
        case .unreadableSubquestFile(let id): return "could not read subquest file: \(id)"
        }
    }
}

public enum QuestKind: String, Codable, Equatable, Sendable, CaseIterable {
    case quest = "quest"
    case side = "side"
}

public enum QuestStatus: String, Codable, Equatable, Sendable, CaseIterable {
    case waiting = "waiting"
    case running = "running"
    case done = "done"
    case blocked = "blocked"
}

public enum SubquestStatus: String, Codable, Equatable, Sendable, CaseIterable {
    case open = "open"
    case done = "done"
}

public struct Subquest: Sendable, Equatable {
    public let id: String
    public var goal: String
    public var worker: String
    public var status: SubquestStatus
    public var terminal: String?
    public var result: String?

    public init(
        id: String,
        goal: String,
        worker: String = "none",
        status: SubquestStatus = .open,
        terminal: String? = nil,
        result: String? = nil
    ) {
        self.id = id
        self.goal = goal
        self.worker = worker
        self.status = status
        self.terminal = terminal
        self.result = result
    }
}

public struct QuestHandoff: Sendable, Equatable {
    public let quest: Quest
    public let openSubquests: [Subquest]
    public let handoffNote: String

    public init(quest: Quest, openSubquests: [Subquest], handoffNote: String) {
        self.quest = quest
        self.openSubquests = openSubquests
        self.handoffNote = handoffNote
    }
}

public struct Quest: Sendable, Equatable {
    public let id: String
    public var goal: String
    public var kind: QuestKind
    public var status: QuestStatus
    public var created: Date
    public var handoffNote: String?

    public init(
        id: String,
        goal: String,
        kind: QuestKind = .quest,
        status: QuestStatus = .waiting,
        created: Date = Date(),
        handoffNote: String? = nil
    ) {
        self.id = id
        self.goal = goal
        self.kind = kind
        self.status = status
        self.created = created
        self.handoffNote = handoffNote
    }

    // MARK: - paths

    /// The quest records root: `$TOB_QUESTS`, default `~/.tob/quests`.
    public static func questsRoot(env: String?, home: URL) -> URL {
        var raw = home.appendingPathComponent(".tob/quests", isDirectory: true).path
        if let env, !env.isEmpty {
            raw = env
        }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    public static func questFileURL(root: URL, id: String) -> URL {
        root.appendingPathComponent(id, isDirectory: true).appendingPathComponent("quest.md", isDirectory: false)
    }

    public static func handoffFileURL(root: URL, id: String) -> URL {
        root.appendingPathComponent(id, isDirectory: true).appendingPathComponent("handoff.md", isDirectory: false)
    }

    public static func subquestDirURL(root: URL, questId: String) -> URL {
        root.appendingPathComponent(questId, isDirectory: true).appendingPathComponent("subquests", isDirectory: true)
    }

    public static func subquestFileURL(root: URL, questId: String, subId: String) -> URL {
        subquestDirURL(root: root, questId: questId).appendingPathComponent("\(subId).md", isDirectory: false)
    }

    // MARK: - dates

    public static func iso8601(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }

    public static func date(from iso: String) -> Date? {
        ISO8601DateFormatter().date(from: iso)
    }

    // MARK: - small helpers

    /// The worker values a subquest may carry: `qwen`, `flint`, or `none`.
    public static func isValidWorker(_ worker: String) -> Bool {
        worker == "qwen" || worker == "flint" || worker == "none"
    }

    /// The `quest.md` body: front matter with id, goal, status, created, then a heading.
    public static func questMarkdown(_ quest: Quest) -> String {
        "---\nid: \(quest.id)\nkind: \(quest.kind.rawValue)\ngoal: \(quest.goal)\nstatus: \(quest.status.rawValue)\ncreated: \(iso8601(quest.created))\n---\n\n# Quest \(quest.id)\n"
    }

    /// The `subquests/<id>.md` body: front matter with id, goal, worker, status, terminal, result, then a heading.
    public static func subquestMarkdown(_ sub: Subquest) -> String {
        "---\nid: \(sub.id)\ngoal: \(sub.goal)\nworker: \(sub.worker)\nstatus: \(sub.status.rawValue)\nterminal: \(sub.terminal ?? "none")\nresult: \(sub.result ?? "none")\n---\n\n# Sub \(sub.id)\n"
    }

    // MARK: - create

    /// `tob quest new <goal>`: create a quest record in `root`, status `waiting`.
    /// A side quest uses the same records and does not change any other quest.
    @discardableResult
    public static func newQuest(root: URL, goal: String, kind: QuestKind = .quest, now: Date = Date()) throws -> Quest {
        let id = try nextQuestID(root: root)
        let dir = root.appendingPathComponent(id, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        let quest = Quest(id: id, goal: goal, kind: kind, status: .waiting, created: now)
        try questMarkdown(quest).write(to: questFileURL(root: root, id: id), atomically: true, encoding: .utf8)
        try handoffMarkdown(quest: quest).write(to: handoffFileURL(root: root, id: id), atomically: true, encoding: .utf8)
        try FileManager.default.createDirectory(at: subquestDirURL(root: root, questId: id), withIntermediateDirectories: true, attributes: nil)
        return quest
    }

    /// `tob quest sub <quest-id> <goal> [--worker qwen|flint]`: add a subquest to a quest.
    public static func addSubquest(root: URL, questId: String, goal: String, worker: String) throws -> Subquest {
        let quest = try loadQuest(root: root, id: questId)
        guard isValidWorker(worker) else { throw QuestError.invalidWorker(worker) }
        let subId = try nextSubID(questId: questId, in: root)
        let sub = Subquest(id: subId, goal: goal, worker: worker)
        try subquestMarkdown(sub).write(to: subquestFileURL(root: root, questId: quest.id, subId: sub.id), atomically: true, encoding: .utf8)
        return sub
    }

    // MARK: - read

    /// Load one quest: its `quest.md` front matter plus the `handoff.md` resume note.
    public static func loadQuest(root: URL, id: String) throws -> Quest {
        let url = questFileURL(root: root, id: id)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw QuestError.unknownQuest(id)
        }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw QuestError.unreadableQuestFile(id)
        }
        let quest = parseQuest(id: id, contents: contents)
        let note: String
        do {
            note = try String(contentsOf: handoffFileURL(root: root, id: id), encoding: .utf8)
        } catch {
            throw QuestError.unreadableQuestFile(id)
        }
        return Quest(
            id: quest.id,
            goal: quest.goal,
            kind: quest.kind,
            status: quest.status,
            created: quest.created,
            handoffNote: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    /// All quests under `root`, sorted by id.
    public static func listQuests(root: URL) throws -> [Quest] {
        var quests: [Quest] = []
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        let entries = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.nameKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        let sorted = entries.sorted { $0.path < $1.path }
        for url in sorted {
            var isDir = ObjCBool(false)
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue {
                continue
            }
            quests.append(try loadQuest(root: root, id: url.lastPathComponent))
        }
        return quests.sorted { Self.questIDLessThan($0.id, $1.id) }
    }

    /// The subquests of one quest, sorted by id. An unknown quest yields none.
    public static func subs(of questId: String, root: URL) throws -> [Subquest] {
        let dir = subquestDirURL(root: root, questId: questId)
        guard FileManager.default.fileExists(atPath: dir.path) else { return [] }
        let names = try FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles]
        )
        var subs: [Subquest] = []
        for name in names.map({ $0.lastPathComponent }).sorted(by: { $0 < $1 }) where name.hasSuffix(".md") {
            let subId = String(name.dropLast(3))
            subs.append(try loadSub(questId: questId, subId: subId, root: root))
        }
        return subs.sorted { Self.questIDLessThan($0.id, $1.id) }
    }

    /// Load one subquest of one quest.
    public static func loadSub(questId: String, subId: String, root: URL) throws -> Subquest {
        let url = subquestFileURL(root: root, questId: questId, subId: subId)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw QuestError.unknownSubquest(subId)
        }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw QuestError.unreadableSubquestFile(subId)
        }
        return parseSub(id: subId, questId: questId, contents: contents)
    }

    // MARK: - handoff

    /// The handoff for one quest: its goal and status, every subquest that is not
    /// done, and the handoff note.
    public static func handoff(root: URL, questId: String) throws -> QuestHandoff {
        let quest = try loadQuest(root: root, id: questId)
        let subs = try subs(of: questId, root: root)
        let open = subs.filter { $0.status != .done }.sorted { Self.questIDLessThan($0.id, $1.id) }
        return QuestHandoff(
            quest: quest,
            openSubquests: open,
            handoffNote: quest.handoffNote ?? ""
        )
    }

    /// One loop tick. A side quest prints `SIDE`. A quest prints `GOAL`.
    /// Open subquests are listed under it. This does not start an agent.
    public static func loopLine(root: URL, questId: String) throws -> String {
        let handoff = try handoff(root: root, questId: questId)
        let label = handoff.quest.kind == .side ? "SIDE" : "GOAL"
        var lines = ["\(label) \(handoff.quest.id) \(handoff.quest.goal)"]
        for sub in handoff.openSubquests {
            lines.append("  \(sub.id) worker:\(sub.worker) \(sub.goal)")
        }
        if handoff.quest.status == .done {
            lines.append("done")
        }
        return lines.joined(separator: "\n")
    }

    /// Append one dated line to a quest's handoff note and return the new content.
    public static func log(root: URL, questId: String, note: String, now: Date = Date()) throws -> String {
        let quest = try loadQuest(root: root, id: questId)
        let url = handoffFileURL(root: root, id: questId)
        var content = quest.handoffNote ?? "No handoff yet."
        content = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if !content.isEmpty, !content.hasSuffix("\n") {
            content += "\n"
        }
        content += "- \(iso8601(now)) · \(note)\n"
        try content.write(to: url, atomically: true, encoding: .utf8)
        return content
    }

    // MARK: - done

    /// `tob quest done <id>`: set a quest's status to done.
    public static func setQuestDone(root: URL, questId: String) throws {
        let quest = try loadQuest(root: root, id: questId)
        let done = Quest(id: quest.id, goal: quest.goal, kind: quest.kind, status: .done, created: quest.created, handoffNote: quest.handoffNote)
        try questMarkdown(done).write(to: questFileURL(root: root, id: done.id), atomically: true, encoding: .utf8)
    }

    /// `tob quest sub-done <quest-id> <sub-id>`: mark one subquest of one quest done.
    public static func subDone(root: URL, questId: String, subId: String) throws {
        let quest = try loadQuest(root: root, id: questId)
        var sub = try loadSub(questId: questId, subId: subId, root: root)
        sub.status = .done
        try subquestMarkdown(sub).write(to: subquestFileURL(root: root, questId: quest.id, subId: sub.id), atomically: true, encoding: .utf8)
    }

    // MARK: - ids

    /// The next quest id, `q-<n>`, above the highest one on disk.
    public static func nextQuestID(root: URL) throws -> String {
        var highest = 0
        if let entries = try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.nameKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for url in entries {
                var isDir = ObjCBool(false)
                if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue, let number = Self.questNumber(from: url.lastPathComponent) {
                    highest = max(highest, number)
                }
            }
        }
        return "q-\(highest + 1)"
    }

    /// The next subquest id under a quest: `<quest-id>-<n>`.
    public static func nextSubID(questId: String, in root: URL) throws -> String {
        let dir = subquestDirURL(root: root, questId: questId)
        var highest = 0
        if FileManager.default.fileExists(atPath: dir.path), let names = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles]
        ) {
            for name in names.map({ $0.lastPathComponent }).sorted(by: { $0 < $1 }).filter({ $0.hasSuffix(".md") }) {
                let base = String(name.dropLast(3))
                let suffix = String(base.dropFirst(questId.count + 1))
                if let number = Int(suffix) {
                    highest = max(highest, number)
                }
            }
        }
        return "\(questId)-\(highest + 1)"
    }

    // MARK: - private

    static func questNumber(from name: String) -> Int? {
        guard name.hasPrefix("q-") else { return nil }
        let digits = String(name.dropFirst(2))
        guard let number = Int(digits), !digits.isEmpty else { return nil }
        return number
    }

    /// The trailing number of a quest or subquest id, for natural ordering: `q-2` before `q-10`.
    static func questIDNumber(from id: String) -> Int? {
        var digits = ""
        for character in id.reversed() {
            if character.isNumber { digits.insert(character, at: digits.startIndex) } else { break }
        }
        return digits.isEmpty ? nil : Int(digits)
    }

    /// Order quest and subquest ids by their trailing number, so `q-2` comes before `q-10`.
    static func questIDLessThan(_ lhs: String, _ rhs: String) -> Bool {
        let lhsNumber = questIDNumber(from: lhs) ?? Int.max
        let rhsNumber = questIDNumber(from: rhs) ?? Int.max
        if lhsNumber != rhsNumber { return lhsNumber < rhsNumber }
        return lhs < rhs
    }

    static func handoffMarkdown(quest: Quest) -> String {
        "No handoff yet.\n"
    }

    static func parseQuest(id: String, contents: String) -> Quest {
        var fields: [String: String] = [:]
        var lines = contents.components(separatedBy: "\n")
        if lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) == "---" {
            var index = 1
            while index < lines.count {
                let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
                if line == "---" { break }
                if let colon = line.firstIndex(of: ":") {
                    let key = String(line[..<colon]).trimmingCharacters(in: .whitespacesAndNewlines)
                    let value = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    fields[key] = value
                }
                index += 1
            }
        }
        let status = QuestStatus(rawValue: fields["status"] ?? "") ?? .waiting
        let kind = QuestKind(rawValue: fields["kind"] ?? "") ?? .quest
        let created = fields["created"].flatMap { Quest.date(from: $0) } ?? Date()
        return Quest(
            id: fields["id"] ?? id,
            goal: fields["goal"] ?? "",
            kind: kind,
            status: status,
            created: created,
            handoffNote: nil
        )
    }

    static func parseSub(id: String, questId: String, contents: String) -> Subquest {
        var fields: [String: String] = [:]
        var lines = contents.components(separatedBy: "\n")
        if lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) == "---" {
            var index = 1
            while index < lines.count {
                let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
                if line == "---" { break }
                if let colon = line.firstIndex(of: ":") {
                    let key = String(line[..<colon]).trimmingCharacters(in: .whitespacesAndNewlines)
                    let value = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    fields[key] = value
                }
                index += 1
            }
        }
        let subId = fields["id"] ?? id
        let worker = fields["worker"] ?? "none"
        let status = SubquestStatus(rawValue: fields["status"] ?? "") ?? .open
        return Subquest(
            id: subId,
            goal: fields["goal"] ?? "",
            worker: worker,
            status: status,
            terminal: fields["terminal"].flatMap { $0.isEmpty ? nil : $0 },
            result: fields["result"].flatMap { $0.isEmpty ? nil : $0 }
        )
    }
}
