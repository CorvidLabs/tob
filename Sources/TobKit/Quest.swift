import Foundation

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/**
 * A Tob quest: one goal an agent pursues, plus the subquests that let a single
 * agent reset its context and resume.
 *
 * Records live under `$TOB_QUESTS` (default `~/.tob/quests`), one directory per
 * quest:
 *
 * - `<id>/quest.md` — id, goal, status (`waiting|running|done|blocked`), optional `blocked_reason`
 * - `<id>/handoff.md` — a short resume note; `log` appends dated lines to it
 * - `<id>/subquests/<sub>.md` — id, goal, worker (`qwen|flint|none`), status, terminal, result, optional `blocked_reason`
 *
 * A quest may have many subquests at once; the handoff lists every subquest that
 * is not done. This is a pointer record, not a second ledger: it keeps the quest's
 * own state, and never a copy of an agent's context.
 *
 * Every write of a quest record is atomic (write to a temp file, then rename over
 * the target) and every operation that touches more than one record file holds an
 * exclusive lock on `<TOB_QUESTS>/.lock` for the operation's duration, so
 * concurrent `tob quest` processes never lose a write. Single-file reads stay
 * lock-free.
 */
public enum QuestError: Error, Equatable, CustomStringConvertible {
    case unknownQuest(String)
    case unknownSubquest(String)
    case subNotInQuest(String, String)
    case invalidWorker(String)
    case unreadableQuestFile(String)
    case unreadableSubquestFile(String)
    case invalidBlockedReason(String)
    case questLockFailed(String)
    case questWriteFailed(String)

    public var description: String {
        switch self {
        case .unknownQuest(let id): return "unknown quest: \(id)"
        case .unknownSubquest(let id): return "unknown subquest: \(id)"
        case .subNotInQuest(let quest, let sub): return "subquest \(sub) is not a sub of quest \(quest)"
        case .invalidWorker(let worker): return "invalid worker: \(worker) (use qwen, flint, or none)"
        case .unreadableQuestFile(let id): return "could not read quest file: \(id)"
        case .unreadableSubquestFile(let id): return "could not read subquest file: \(id)"
        case .invalidBlockedReason(let reason): return "invalid blocked reason: \(reason)"
        case .questLockFailed(let path): return "could not lock the quest store at: \(path)"
        case .questWriteFailed(let path): return "could not write the quest record at: \(path)"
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

public enum Substatus: String, Codable, Equatable, Sendable, CaseIterable {
    case open = "open"
    case done = "done"
    case blocked = "blocked"
}

public struct Subquest: Sendable, Equatable {
    public let id: String
    public var goal: String
    public var worker: String
    public var status: Substatus
    public var terminal: String?
    public var result: String?
    public var blockedReason: String?

    public init(
        id: String,
        goal: String,
        worker: String = "none",
        status: Substatus = .open,
        terminal: String? = nil,
        result: String? = nil,
        blockedReason: String? = nil
    ) {
        self.id = id
        self.goal = goal
        self.worker = worker
        self.status = status
        self.terminal = terminal
        self.result = result
        self.blockedReason = blockedReason
    }
}

public struct QuestHandoff: Sendable, Equatable {
    public let quest: Quest
    public let openSubquests: [Subquest]
    public let handoffNote: String
    public let blockedReason: String?

    public init(quest: Quest, openSubquests: [Subquest], handoffNote: String, blockedReason: String? = nil) {
        self.quest = quest
        self.openSubquests = openSubquests
        self.handoffNote = handoffNote
        self.blockedReason = blockedReason
    }
}

public struct Quest: Sendable, Equatable {
    public let id: String
    public var goal: String
    public var kind: QuestKind
    public var status: QuestStatus
    public let created: Date
    public var handoffNote: String?
    public var blockedReason: String?

    public init(
        id: String,
        goal: String,
        kind: QuestKind = .quest,
        status: QuestStatus = .waiting,
        created: Date = Date(),
        handoffNote: String? = nil,
        blockedReason: String? = nil
    ) {
        self.id = id
        self.goal = goal
        self.kind = kind
        self.status = status
        self.created = created
        self.handoffNote = handoffNote
        self.blockedReason = blockedReason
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
    /// A blocked quest adds its `blocked_reason` line.
    public static func questMarkdown(_ quest: Quest) -> String {
        var lines = [
            "---",
            "id: \(quest.id)",
            "kind: \(quest.kind.rawValue)",
            "goal: \(quest.goal)",
            "status: \(quest.status.rawValue)",
            "created: \(iso8601(quest.created))",
        ]
        if let blockedReason = quest.blockedReason, !blockedReason.isEmpty {
            lines.append("blocked_reason: \(blockedReason)")
        }
        lines.append("---")
        lines.append("")
        lines.append("# Quest \(quest.id)")
        return lines.joined(separator: "\n") + "\n"
    }

    /// The `subquests/<id>.md` body: front matter with id, goal, worker, status, terminal, result, then a heading.
    /// A blocked subquest adds its `blocked_reason` line.
    public static func subquestMarkdown(_ sub: Subquest) -> String {
        var lines = [
            "---",
            "id: \(sub.id)",
            "goal: \(sub.goal)",
            "worker: \(sub.worker)",
            "status: \(sub.status.rawValue)",
            "terminal: \(sub.terminal ?? "none")",
            "result: \(sub.result ?? "none")",
        ]
        if let blockedReason = sub.blockedReason, !blockedReason.isEmpty {
            lines.append("blocked_reason: \(blockedReason)")
        }
        lines.append("---")
        lines.append("")
        lines.append("# Sub \(sub.id)")
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - create

    /// `tob quest new <goal>`: create a quest record in `root`, status `waiting`.
    /// A side quest uses the same records and does not change any other quest.
    @discardableResult
    public static func newQuest(root: URL, goal: String, kind: QuestKind = .quest, now: Date = Date()) throws -> Quest {
        try withQuestLock(root) {
            let id = try nextQuestID(root: root)
            let dir = root.appendingPathComponent(id, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            let quest = Quest(id: id, goal: goal, kind: kind, status: .waiting, created: now)
            try writeAtomically(questMarkdown(quest), to: questFileURL(root: root, id: id))
            try writeAtomically(handoffMarkdown(quest: quest), to: handoffFileURL(root: root, id: id))
            try FileManager.default.createDirectory(at: subquestDirURL(root: root, questId: id), withIntermediateDirectories: true, attributes: nil)
            return quest
        }
    }

    /// `tob quest sub <quest-id> <goal> [--worker qwen|flint|none]`: add a subquest to a quest.
    /// Works on a side quest too; a side quest still never changes another quest.
    public static func addSubquest(root: URL, questId: String, goal: String, worker: String) throws -> Subquest {
        try withQuestLock(root) {
            let quest = try loadQuest(root: root, id: questId)
            guard isValidWorker(worker) else { throw QuestError.invalidWorker(worker) }
            let subId = try nextSubID(questId: questId, in: root)
            let sub = Subquest(id: subId, goal: goal, worker: worker)
            try writeAtomically(subquestMarkdown(sub), to: subquestFileURL(root: root, questId: quest.id, subId: sub.id))
            return sub
        }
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
            handoffNote: note.trimmingCharacters(in: .whitespacesAndNewlines),
            blockedReason: quest.blockedReason
        )
    }

    /// All quests under `root`, sorted by id. Dotfiles and temp debris never appear.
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
            let name = url.lastPathComponent
            if name.hasPrefix(".") { continue }
            if name.contains(".tmp-") { continue }
            var isDir = ObjCBool(false)
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue {
                continue
            }
            quests.append(try loadQuest(root: root, id: url.lastPathComponent))
        }
        return quests.sorted { Self.questIDLessThan($0.id, $1.id) }
    }

    /// The subquests of one quest, sorted by id. An unknown quest yields none. Dotfiles never appear.
    public static func subs(of questId: String, root: URL) throws -> [Subquest] {
        let dir = subquestDirURL(root: root, questId: questId)
        guard FileManager.default.fileExists(atPath: dir.path) else { return [] }
        let names = try FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.nameKey],
            options: [.skipsHiddenFiles]
        )
        var subs: [Subquest] = []
        for name in names.map({ $0.lastPathComponent }).sorted(by: { $0 < $1 }) where name.hasSuffix(".md") && !name.hasPrefix(".") {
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
            handoffNote: quest.handoffNote ?? "",
            blockedReason: quest.blockedReason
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
            if sub.status == .blocked, let reason = sub.blockedReason, !reason.isEmpty {
                lines.append("    blocked: \(reason)")
            }
        }
        if handoff.quest.status == .done {
            lines.append("done")
        }
        if handoff.quest.status == .blocked, let reason = handoff.quest.blockedReason, !reason.isEmpty {
            lines.append("blocked: \(reason)")
        }
        return lines.joined(separator: "\n")
    }

    /// Append one dated line to a quest's handoff note and return the new content.
    public static func log(root: URL, questId: String, note: String, now: Date = Date()) throws -> String {
        try withQuestLock(root) {
            let quest = try loadQuest(root: root, id: questId)
            let url = handoffFileURL(root: root, id: questId)
            var content = quest.handoffNote ?? "No handoff yet."
            content = content.trimmingCharacters(in: .whitespacesAndNewlines)
            if !content.isEmpty, !content.hasSuffix("\n") {
                content += "\n"
            }
            content += "- \(iso8601(now)) · \(note)\n"
            try writeAtomically(content, to: url)
            return content
        }
    }

    // MARK: - loop json

    /// One machine-readable snapshot of a quest: id, kind, goal, status and the open
    /// subquests. Printed as one pretty-printed, sorted-keys JSON object; never starts
    /// a process.
    public static func loopJSON(root: URL, questId: String) throws -> String {
        let snapshot = try loopSnapshot(root: root, questId: questId)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        guard let json = String(data: data, encoding: .utf8) else { throw QuestError.unreadableQuestFile(questId) }
        return json
    }

    /// The `loop --json` snapshot of one quest, built from its own record files.
    public static func loopSnapshot(root: URL, questId: String) throws -> QuestLoopSnapshot {
        let handoff = try handoff(root: root, questId: questId)
        let openSubquests = handoff.openSubquests.map { sub in
            QuestLoopSnapshot.OpenSubquest(
                id: sub.id,
                goal: sub.goal,
                worker: sub.worker,
                status: sub.status.rawValue
            )
        }
        return QuestLoopSnapshot(
            id: handoff.quest.id,
            kind: handoff.quest.kind,
            goal: handoff.quest.goal,
            status: handoff.quest.status,
            openSubquests: openSubquests
        )
    }

    // MARK: - done

    /// `tob quest done <id>`: set a quest's status to done. Clears any blocked reason.
    public static func setQuestDone(root: URL, questId: String) throws {
        try withQuestLock(root) {
            let quest = try loadQuest(root: root, id: questId)
            let done = Quest(id: quest.id, goal: quest.goal, kind: quest.kind, status: .done, created: quest.created, handoffNote: quest.handoffNote, blockedReason: nil)
            try writeAtomically(questMarkdown(done), to: questFileURL(root: root, id: done.id))
        }
    }

    /// `tob quest sub-done <quest-id> <sub-id>`: mark one subquest of one quest done.
    /// Clears the sub's blocked reason.
    public static func subDone(root: URL, questId: String, subId: String) throws {
        try withQuestLock(root) {
            let quest = try loadQuest(root: root, id: questId)
            var sub = try loadSub(questId: questId, subId: subId, root: root)
            sub.status = .done
            sub.blockedReason = nil
            try writeAtomically(subquestMarkdown(sub), to: subquestFileURL(root: root, questId: quest.id, subId: sub.id))
        }
    }

    // MARK: - block

    /// `tob quest block <id> <reason>`: set status `blocked` plus a `blocked_reason` on a
    /// quest or subquest. `done`/`sub-done` clear it.
    public static func block(root: URL, id: String, reason: String) throws {
        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedReason.isEmpty || trimmedReason.contains("\n") {
            throw QuestError.invalidBlockedReason(reason)
        }
        try withQuestLock(root) {
            // One lock covers the lookup, the read and the write, so a concurrent done or
            // sub-done cannot be clobbered by a stale snapshot. An unreadable quest file
            // throws its real QuestError; an unknown quest id just means the id may name a
            // subquest instead, so the sub search runs after it.
            var quest: Quest?
            do {
                quest = try loadQuest(root: root, id: id)
            } catch {
                if let unknown = error as? QuestError, unknown == QuestError.unknownQuest(id) {
                    quest = nil
                } else {
                    throw error
                }
            }
            if let quest = quest {
                let blocked = Quest(
                    id: quest.id,
                    goal: quest.goal,
                    kind: quest.kind,
                    status: .blocked,
                    created: quest.created,
                    handoffNote: quest.handoffNote,
                    blockedReason: reason
                )
                try writeAtomically(questMarkdown(blocked), to: questFileURL(root: root, id: blocked.id))
                return
            }
            for quest in try listQuests(root: root) {
                let subs = try subs(of: quest.id, root: root)
                if let sub = subs.first(where: { $0.id == id }) {
                    var blockedSub = sub
                    blockedSub.status = .blocked
                    blockedSub.blockedReason = reason
                    try writeAtomically(subquestMarkdown(blockedSub), to: subquestFileURL(root: root, questId: quest.id, subId: blockedSub.id))
                    return
                }
            }
            throw QuestError.unknownQuest(id)
        }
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

    // MARK: - atomic writes and locking

    /// Write `content` to `<target>.tmp-<pid>-<rand>` in the target's directory, then
    /// rename it over the target. The rename makes the write atomic; a failure removes the
    /// temp file and throws a loud `QuestError`.
    private static func writeAtomically(_ content: String, to url: URL) throws {
        let directory = url.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        }
        let tempURL = directory.appendingPathComponent("\(url.lastPathComponent).tmp-\(ProcessInfo.processInfo.processIdentifier)-\(UUID().uuidString)", isDirectory: false)
        defer {
            // The rename takes the temp file when it succeeds; on any failure before that the
            // temp file is debris, so remove it before the error propagates.
            if FileManager.default.fileExists(atPath: tempURL.path) {
                try? FileManager.default.removeItem(at: tempURL)
            }
        }
        let data = content.data(using: .utf8) ?? Data()
        let fd = open(tempURL.path, O_WRONLY | O_CREAT | O_TRUNC, 0o644)
        if fd < 0 { throw QuestError.questWriteFailed(url.path) }
        try data.withUnsafeBytes { buffer -> Void in
            let base = buffer.baseAddress!.assumingMemoryBound(to: UInt8.self)
            var offset = 0
            while offset < buffer.count {
                let written = write(fd, base + offset, buffer.count - offset)
                if written <= 0 { close(fd); throw QuestError.questWriteFailed(url.path) }
                offset += written
            }
        }
        close(fd)
        if rename(tempURL.path, url.path) != 0 { throw QuestError.questWriteFailed(url.path) }
    }

    /// The quest store's lock file: an exclusive `flock` is taken here for the
    /// multi-file operations, and released when the scoped body returns.
    private static func questLockURL(root: URL) -> URL {
        root.appendingPathComponent(".lock", isDirectory: false)
    }

    /// Acquire the store-wide exclusive lock, blocking until it is held.
    private static func acquireQuestLock(root: URL) throws -> Int32 {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: nil)
        let url = Quest.questLockURL(root: root)
        let fd = open(url.path, O_RDWR | O_CREAT, 0o644)
        if fd < 0 { throw QuestError.questLockFailed(url.path) }
        if flock(fd, Int32(LOCK_EX)) != 0 { close(fd); throw QuestError.questLockFailed(url.path) }
        return fd
    }

    /// Release the store-wide exclusive lock.
    private static func releaseQuestLock(_ fd: Int32) {
        flock(fd, Int32(LOCK_UN))
        close(fd)
    }

    /// Run `body` holding the store's exclusive lock for the operation's duration. The
    /// lock is also the sweep point for stale temp debris left behind by killed processes.
    @discardableResult
    public static func withQuestLock<T>(_ root: URL, _ body: () throws -> T) throws -> T {
        let fd = try acquireQuestLock(root: root)
        defer { releaseQuestLock(fd) }
        try sweepStaleTempFiles(in: root)
        return try body()
    }

    /// Remove stale `<name>.tmp-*` debris a killed process left behind. Runs at lock
    /// acquisition, so it only ever runs while no other quest writer holds the store.
    /// Temp files are created next to their target, i.e. inside `<root>/<id>/` and
    /// `<root>/<id>/subquests/`, so the sweep walks one level of quest directories.
    private static func sweepStaleTempFiles(in root: URL) throws {
        guard FileManager.default.fileExists(atPath: root.path) else { return }
        let topEntries = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        var scanRoots = [root]
        for url in topEntries {
            var isDir = ObjCBool(false)
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                scanRoots.append(url)
                let subquests = url.appendingPathComponent("subquests", isDirectory: true)
                if FileManager.default.fileExists(atPath: subquests.path) {
                    scanRoots.append(subquests)
                }
            }
        }
        for scanRoot in scanRoots {
            let entries = try FileManager.default.contentsOfDirectory(
                at: scanRoot,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: []
            )
            for url in entries where url.lastPathComponent.contains(".tmp-") {
                var isDir = ObjCBool(false)
                if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue { continue }
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    // MARK: - parsing

    static func parseQuest(id: String, contents: String) -> Quest {
        var fields: [String: String] = [:]
        let lines = contents.components(separatedBy: "\n")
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
            handoffNote: nil,
            blockedReason: fields["blocked_reason"].flatMap { $0.isEmpty ? nil : $0 }
        )
    }

    static func parseSub(id: String, questId: String, contents: String) -> Subquest {
        var fields: [String: String] = [:]
        let lines = contents.components(separatedBy: "\n")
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
        let status = Substatus(rawValue: fields["status"] ?? "") ?? .open
        return Subquest(
            id: subId,
            goal: fields["goal"] ?? "",
            worker: worker,
            status: status,
            terminal: fields["terminal"].flatMap { $0.isEmpty ? nil : $0 },
            result: fields["result"].flatMap { $0.isEmpty ? nil : $0 },
            blockedReason: fields["blocked_reason"].flatMap { $0.isEmpty ? nil : $0 }
        )
    }
}

/// The `loop --json` snapshot of one quest: id, kind, goal, status and the open
/// subquests, each with id, goal, worker and status.
public struct QuestLoopSnapshot: Codable, Equatable, Sendable {
    public struct OpenSubquest: Codable, Equatable, Sendable {
        public let id: String
        public let goal: String
        public let worker: String
        public let status: String

        public init(id: String, goal: String, worker: String, status: String) {
            self.id = id
            self.goal = goal
            self.worker = worker
            self.status = status
        }
    }

    public let id: String
    public let kind: QuestKind
    public let goal: String
    public let status: QuestStatus
    public let openSubquests: [OpenSubquest]

    public init(id: String, kind: QuestKind, goal: String, status: QuestStatus, openSubquests: [OpenSubquest]) {
        self.id = id
        self.kind = kind
        self.goal = goal
        self.status = status
        self.openSubquests = openSubquests
    }

    public enum CodingKeys: String, CodingKey {
        case id = "id"
        case kind = "kind"
        case goal = "goal"
        case status = "status"
        case openSubquests = "open_subquests"
    }
}
