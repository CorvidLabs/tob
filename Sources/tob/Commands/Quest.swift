import ArgumentParser
import Foundation
import TobKit
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// MARK: - quest

/// `tob quest` — one goal per quest, with subquests that let one agent reset its context and resume.
struct QuestCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "quest",
        abstract: "Tob quests: one goal per quest, side quests beside it, and subquests that let one agent reset its context and resume.",
        subcommands: [
            QuestNew.self,
            QuestSide.self,
            QuestSub.self,
            QuestList.self,
            QuestHandoff.self,
            QuestLoop.self,
            QuestLog.self,
            QuestDone.self,
            QuestSubDone.self,
            QuestBlock.self,
        ]
    )
}

struct QuestNew: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "new", abstract: "Create a quest with the given goal.")

    @Argument(help: "The quest goal.")
    var goal: String

    mutating func run() throws {
        // An empty goal would create a goal-less quest record; reject it as a
        // plain usage error before anything is written (quest q-6-4).
        guard !goal.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ValidationError("quest new: a goal is required (got an empty goal)")
        }
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quest = try Quest.newQuest(root: root, goal: goal, kind: .quest)
            print(quest.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest new: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest new failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSide: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "side", abstract: "Create a side quest. It does not change any other quest.")

    @Argument(help: "The side-quest goal.")
    var goal: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quest = try Quest.newQuest(root: root, goal: goal, kind: .side)
            print(quest.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest side: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest side failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSub: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "sub", abstract: "Add a subquest to a quest.")

    @Argument(help: "The parent quest id, e.g. q-1.")
    var questId: String

    @Argument(help: "The subquest goal.")
    var goal: String

    @Option(name: .long, help: "Worker for the subquest: a seats-config seat name, e.g. qwen4 | bonsai | none (default: none).")
    var worker: String = "none"

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let sub = try Quest.addSubquest(root: root, questId: questId, goal: goal, worker: worker)
            print(sub.id)
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest sub: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest sub failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List Tob quests, and each quest's subquests.")

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let quests = try Quest.listQuests(root: root)
            if quests.isEmpty {
                print("no quests yet. Start one with: tob quest new \"<goal>\"")
                return
            }
            // The list renders through the shared board renderer (TOB-18):
            // tree characters, one status glyph per quest, the blocked reason
            // beneath the blocked row, ANSI color only for a terminal.
            var rows: [BoardRow] = []
            for quest in quests {
                let subs = try Quest.subs(of: quest.id, root: root)
                rows.append(BoardRow(
                    label: "\(quest.id)  \(quest.kind.rawValue)  \(quest.status.rawValue)  \(quest.goal)",
                    status: Self.boardStatus(for: quest.status),
                    note: Self.blockedNote(quest.blockedReason),
                    children: subs.map { sub -> BoardRow in
                        BoardRow(
                            label: "\(sub.id)  \(sub.status.rawValue)  worker: \(sub.worker)  \(sub.goal)",
                            status: Self.boardStatus(for: sub.status),
                            note: Self.blockedNote(sub.blockedReason)
                        )
                    }
                ))
            }
            print(BoardRenderer.render(rows: rows, color: Self.colorForOutput()))
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest list: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest list failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The board status for a quest status: running is active, the rest map one to one.
    private static func boardStatus(for status: QuestStatus) -> BoardStatus {
        switch status {
        case .waiting: return .waiting
        case .running: return .active
        case .done: return .done
        case .blocked: return .blocked
        }
    }

    /// The board status for a subquest status: an open subquest waits.
    private static func boardStatus(for status: Substatus) -> BoardStatus {
        switch status {
        case .open: return .waiting
        case .done: return .done
        case .blocked: return .blocked
        }
    }

    /// The `blocked: <reason>` note for a non-empty blocked reason.
    private static func blockedNote(_ reason: String?) -> String? {
        guard let reason, !reason.isEmpty else { return nil }
        return "blocked: \(reason)"
    }

    /// Color when stdout is a terminal and `NO_COLOR` does not turn it off: the
    /// glyphs and labels carry the meaning, the color is decoration for the
    /// terminal (REQ-core-board-2).
    private static func colorForOutput() -> Bool {
        #if canImport(Darwin) || canImport(Glibc)
        let terminal = isatty(STDOUT_FILENO) != 0
        #else
        let terminal = false
        #endif
        return Self.colorDecision(isTerminal: terminal, environment: ProcessInfo.processInfo.environment)
    }

    /// The command's whole color decision minus the two things only the process
    /// can answer — the terminal probe and the environment read — so the wiring
    /// is pinned without a terminal (the seam shape of `Onboard.isInteractive`).
    /// Its result is exactly the `color:` argument `BoardRenderer.render` takes.
    ///
    /// Color needs a terminal, and `NO_COLOR` present and non-empty turns it off
    /// (no-color.org). An unset or empty `NO_COLOR` is not a request, so a real
    /// terminal still gets color.
    static func colorDecision(isTerminal: Bool, environment: [String: String]) -> Bool {
        guard isTerminal else { return false }
        if let noColor = environment["NO_COLOR"], !noColor.isEmpty { return false }
        return true
    }
}

struct QuestHandoff: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "handoff", abstract: "Print a quest's goal, status, open subquests, and handoff note.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let handoff = try Quest.handoff(root: root, questId: id)
            print("\(handoff.quest.kind.rawValue) \(handoff.quest.id) — \(handoff.quest.goal)")
            print("status: \(handoff.quest.status.rawValue)")
            if handoff.quest.status == .blocked, let reason = handoff.quest.blockedReason, !reason.isEmpty {
                print("blocked: \(reason)")
            }
            print("handoff:")
            print(handoff.handoffNote)
            print("open subquests:")
            for sub in handoff.openSubquests {
                print("  \(sub.id)  \(sub.status.rawValue)  worker: \(sub.worker)  \(sub.goal)")
                if sub.status == .blocked, let reason = sub.blockedReason, !reason.isEmpty {
                    print("    blocked: \(reason)")
                }
            }
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest handoff: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest handoff failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestLoop: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "loop", abstract: "Print the goal and open subquests until the quest is done. Does not start an agent.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    @Option(name: .long, help: "Seconds between ticks. Default 60.")
    var interval: Double = 60

    @Option(name: .long, help: "Stop after this many ticks even if the quest is still open.")
    var maxTicks: Int?

    @Flag(name: .long, help: "Print the quest's loop snapshot as JSON instead of ticking.")
    var json = false

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        // Validate --max-ticks before ANY output path (including --json): an
        // invalid argument is a usage error no matter which branch runs. A
        // value of 0 runs zero ticks (nothing printed, exit 0, the quest is
        // untouched); a negative value is a plain usage error (quest q-6-4,
        // review round 4 item 7).
        if let maxTicks, maxTicks < 0 {
            throw ValidationError("quest loop: --max-ticks must be 0 or more (got \(maxTicks))")
        }
        if let maxTicks, maxTicks == 0 { return }
        if json {
            do {
                let payload = try Quest.loopJSON(root: root, questId: id)
                print(payload)
            } catch let error as QuestError {
                FileHandle.standardError.write(Data("quest loop: \(error)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("quest loop failed: \(error)\n".utf8))
                throw ExitCode(1)
            }
            return
        }
        var ticks = 0
        while true {
            let line: String
            let status: QuestStatus
            do {
                line = try Quest.loopLine(root: root, questId: id)
                status = try Quest.loadQuest(root: root, id: id).status
            } catch let error as QuestError {
                FileHandle.standardError.write(Data("quest loop: \(error)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("quest loop failed: \(error)\n".utf8))
                throw ExitCode(1)
            }
            print(line)
            ticks += 1
            if status == .done { return }
            if let maxTicks, ticks >= maxTicks { return }
            if interval > 0 {
                Thread.sleep(forTimeInterval: interval)
            }
        }
    }
}

struct QuestLog: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "log", abstract: "Append one line to a quest's handoff note.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    @Argument(help: "The note to append.")
    var note: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            let content = try Quest.log(root: root, questId: id, note: note)
            print(content.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest log: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest log failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestDone: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "done", abstract: "Mark a quest done.")

    @Argument(help: "The quest id, e.g. q-1.")
    var id: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        do {
            try Quest.setQuestDone(root: root, questId: id)
            // SOURCE 2 (xp-sources-1, witnessed-turn rule): a quest done pays only
            // when tob witnessed the claiming seat's settled turn on it; a bare done
            // records the 0-XP unwitnessed row instead.
            let subs = (try? Quest.subs(of: id, root: root)) ?? []
            for sub in subs where sub.status == .done {
                if try !QuestAwardRecorder.isWitnessed(ledger: ledger, seat: sub.worker, questId: id) {
                    try QuestAwardRecorder.recordUnwitnessed(ledger: ledger, seat: sub.worker, questId: id)
                }
            }
            print("\(id) done")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest done: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest done failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestSubDone: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "sub-done", abstract: "Mark one subquest of one quest done.")

    @Argument(help: "The parent quest id, e.g. q-1.")
    var questId: String

    @Argument(help: "The subquest id, e.g. q-1-1.")
    var subId: String

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        do {
            let sub = try Quest.loadSub(questId: questId, subId: subId, root: root)
            try Quest.subDone(root: root, questId: questId, subId: subId)
            // SOURCE 2 (xp-sources-1, witnessed-turn rule): the sub-done pays only
            // when tob witnessed the claiming seat's settled turn on the quest; a
            // bare sub-done with no witnessed turn records the 0-XP unwitnessed row.
            if try !QuestAwardRecorder.isWitnessed(ledger: ledger, seat: sub.worker, questId: questId) {
                try QuestAwardRecorder.recordUnwitnessed(ledger: ledger, seat: sub.worker, questId: questId)
            }
            print("\(subId) done")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest sub-done: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest sub-done failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

struct QuestBlock: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "block", abstract: "Mark a quest or subquest blocked with a reason.")

    @Argument(help: "The quest or subquest id, e.g. q-1 (a subquest is q-1-2).")
    var id: String

    @Argument(help: "The reason the quest is blocked.")
    var reason: [String]

    mutating func run() throws {
        let kit = TobKit()
        let root = Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory)
        do {
            try Quest.block(root: root, id: id, reason: reason.joined(separator: " "))
            print("\(id) blocked")
        } catch let error as QuestError {
            FileHandle.standardError.write(Data("quest block: \(error)\n".utf8))
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("quest block failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

enum QuestAwardRecorder {
    /// SOURCE 1: the tob-only writer records a SETTLED completion — kind
    /// completion, fixed award (40), witnessed; the settle that called it is the
    /// witnessed turn this row attests.
    static func recordCompletion(ledger: EvidenceLedger, seat: String, questId: String, claim: String, evidence: String) throws {
        _ = try ledger.recordCompletion(actor: seat, workItem: questId, claim: claim, evidence: evidence)
    }

    /// SOURCE 2 (the Leif-confirmed witnessed-turn rule): the bare quest/sub-done
    /// that no witnessed settled turn backs records the 0-XP unwitnessed row — kind
    /// completion, the unwitnessed award value (0), plainly marked unwitnessed.
    static func recordUnwitnessed(ledger: EvidenceLedger, seat: String, questId: String) throws {
        _ = try ledger.recordUnwitnessed(actor: seat, workItem: questId)
    }

    /// Whether the seat's settled turn on the quest was witnessed: a witnessed
    /// completion row for seat + quest is in the ledger (the settle wrote it).
    static func isWitnessed(ledger: EvidenceLedger, seat: String, questId: String) throws -> Bool {
        let events = try ledger.loadEvents()
        return events.contains { $0.actor == seat && $0.kind == "completion" && $0.workItem == questId && $0.witnessed }
    }
}
