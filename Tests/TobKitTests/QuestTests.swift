import XCTest
import Foundation
@testable import TobKit

final class QuestTests: XCTestCase {
    // MARK: - root

    func testQuestsRootDefaultsToHomeAndHonorsEnv() {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quests-home-\(UUID().uuidString)", isDirectory: true)
        XCTAssertEqual(Quest.questsRoot(env: nil, home: home).path, home.appendingPathComponent(".tob/quests", isDirectory: true).path)
        XCTAssertEqual(Quest.questsRoot(env: "/tmp/tob-quests-custom", home: home).path, "/tmp/tob-quests-custom")
    }

    // MARK: - new

    func testNewQuestWritesWaitingRecord() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        XCTAssertEqual(quest.id, "q-1")
        XCTAssertEqual(quest.goal, "Fix the login bug")
        XCTAssertEqual(quest.status, .waiting)

        let loaded = try Quest.loadQuest(root: root, id: "q-1")
        XCTAssertEqual(loaded.id, "q-1")
        XCTAssertEqual(loaded.goal, "Fix the login bug")
        XCTAssertEqual(loaded.status, .waiting)
        XCTAssertEqual(loaded.handoffNote, "No handoff yet.")
    }

    func testNewQuestIdsIncrementAcrossQuests() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let first = try Quest.newQuest(root: root, goal: "First quest")
        let second = try Quest.newQuest(root: root, goal: "Second quest")
        XCTAssertEqual(first.id, "q-1")
        XCTAssertEqual(second.id, "q-2")
    }

    func testSideQuestDoesNotReplaceTheMainQuest() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let main = try Quest.newQuest(root: root, goal: "Drive the vault review")
        let side = try Quest.newQuest(root: root, goal: "Watch the downloads", kind: .side)
        XCTAssertEqual(side.kind, .side)
        XCTAssertEqual(side.id, "q-2")

        let loadedMain = try Quest.loadQuest(root: root, id: main.id)
        XCTAssertEqual(loadedMain.goal, "Drive the vault review")
        XCTAssertEqual(loadedMain.kind, .quest)
        XCTAssertEqual(loadedMain.status, .waiting)

        let loadedSide = try Quest.loadQuest(root: root, id: side.id)
        XCTAssertEqual(loadedSide.kind, .side)
        XCTAssertEqual(loadedSide.goal, "Watch the downloads")
    }

    func testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Drive the vault review")
        _ = try Quest.addSubquest(root: root, questId: quest.id, goal: "Review the diff", worker: "qwen")
        let line = try Quest.loopLine(root: root, questId: quest.id)
        XCTAssertTrue(line.hasPrefix("GOAL q-1 Drive the vault review"))
        XCTAssertTrue(line.contains("q-1-1 worker:qwen Review the diff"))

        let side = try Quest.newQuest(root: root, goal: "Watch the downloads", kind: .side)
        let sideLine = try Quest.loopLine(root: root, questId: side.id)
        XCTAssertEqual(sideLine, "SIDE q-2 Watch the downloads")
    }

    // MARK: - sub

    func testSubQuestAddLoadAndRejectBadWorker() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let sub = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        XCTAssertEqual(sub.id, "q-1-1")
        XCTAssertEqual(sub.goal, "Write the regression test")
        XCTAssertEqual(sub.worker, "qwen")
        XCTAssertEqual(sub.status, .open)

        let loaded = try Quest.loadSub(questId: quest.id, subId: sub.id, root: root)
        XCTAssertEqual(loaded.id, sub.id)
        XCTAssertEqual(loaded.goal, sub.goal)
        XCTAssertEqual(loaded.worker, sub.worker)

        XCTAssertThrowsError(try Quest.addSubquest(root: root, questId: quest.id, goal: "Bad worker", worker: "gpt")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.invalidWorker("gpt"))
        }
    }

    func testSubQuestAddTwoAndDoneOne() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let first = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        let second = try Quest.addSubquest(root: root, questId: quest.id, goal: "Wire the fix", worker: "flint")
        XCTAssertEqual(first.id, "q-1-1")
        XCTAssertEqual(second.id, "q-1-2")

        let subs = try Quest.subs(of: quest.id, root: root)
        XCTAssertEqual(subs.map { $0.id }, [first.id, second.id])

        try Quest.subDone(root: root, questId: quest.id, subId: first.id)
        let subsAfter = try Quest.subs(of: quest.id, root: root)
        XCTAssertEqual(subsAfter.map { $0.id }, [first.id, second.id])
        XCTAssertEqual(subsAfter.first?.status, .done)
        XCTAssertEqual(subsAfter.last?.status, .open)

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.openSubquests.map { $0.id }, [second.id])
        XCTAssertEqual(handoff.quest.status, .waiting)
    }

    func testSubQuestAddToUnknownQuestFails() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertThrowsError(try Quest.addSubquest(root: root, questId: "q-nope", goal: "Write the regression test", worker: "qwen")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
    }

    // MARK: - error handling

    func testHandoffFailsOnUnreadableSubquestFileAndNamesIt() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let sub = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")

        let url = Quest.subquestFileURL(root: root, questId: quest.id, subId: sub.id)
        try FileManager.default.createDirectory(at: Quest.subquestDirURL(root: root, questId: quest.id), withIntermediateDirectories: true, attributes: nil)
        var data = Data("Write the regression test".utf8)
        data.append(Data([0xFF, 0xFE, 0x61]))
        try data.write(to: url, options: .atomic)

        XCTAssertThrowsError(try Quest.handoff(root: root, questId: quest.id)) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unreadableSubquestFile(sub.id))
        }
    }

    func testListQuestsFailsOnUnreadableQuestFile() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let url = Quest.questFileURL(root: root, id: quest.id)
        var data = Data("Fix the login bug".utf8)
        data.append(Data([0xFF, 0xFE, 0x61]))
        try data.write(to: url, options: .atomic)

        XCTAssertThrowsError(try Quest.listQuests(root: root)) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unreadableQuestFile(quest.id))
        }
    }

    func testListQuestsSkipsStrayFilesInQuestRoot() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let stray = root.appendingPathComponent("stray-note.md", isDirectory: false)
        try "stray".write(to: stray, atomically: true, encoding: .utf8)

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, [quest.id])
    }

    // MARK: - list

    func testListQuestsAndSubs() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        _ = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        _ = try Quest.addSubquest(root: root, questId: quest.id, goal: "Wire the fix", worker: "flint")

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, [quest.id])

        let subs = try Quest.subs(of: quest.id, root: root)
        XCTAssertEqual(subs.map { $0.id }, ["\(quest.id)-1", "\(quest.id)-2"])
        XCTAssertTrue(subs.allSatisfy { $0.worker == "qwen" || $0.worker == "flint" || $0.worker == "none" })
    }

    func testQuestAndSubquestIdsSortByTrailingNumber() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        for i in 1...10 {
            try Quest.newQuest(root: root, goal: "Quest number \(i)")
        }

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, (1...10).map { "q-\($0)" })

        let first = try Quest.loadQuest(root: root, id: "q-1")
        for j in 1...10 {
            _ = try Quest.addSubquest(root: root, questId: first.id, goal: "Sub \(j)", worker: "none")
        }
        let subs = try Quest.subs(of: first.id, root: root)
        XCTAssertEqual(subs.map { $0.id }, (1...10).map { "q-1-\($0)" })
    }

    // MARK: - handoff

    func testHandoffShowsAllOpenSubquestsThenOnlyOpenAfterDone() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let first = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        let second = try Quest.addSubquest(root: root, questId: quest.id, goal: "Wire the fix", worker: "flint")

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.quest.goal, "Fix the login bug")
        XCTAssertEqual(handoff.openSubquests.map { $0.id }, [first.id, second.id])
        XCTAssertEqual(handoff.handoffNote, "No handoff yet.")

        try Quest.subDone(root: root, questId: quest.id, subId: first.id)
        let after = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(after.openSubquests.map { $0.id }, [second.id])
        XCTAssertEqual(after.quest.status, .waiting)
    }

    func testHandoffOnMissingQuestIdFails() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertThrowsError(try Quest.handoff(root: root, questId: "q-nope")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
    }

    // MARK: - log

    func testQuestLogAppendsHandoffLine() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let content = try Quest.log(root: root, questId: quest.id, note: "Wrote the regression test")
        XCTAssertTrue(content.contains("Wrote the regression test"))

        let loaded = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertTrue((loaded.handoffNote ?? "").contains("Wrote the regression test"))
    }

    func testQuestLogOnUnknownIdFails() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertThrowsError(try Quest.log(root: root, questId: "q-nope", note: "Wrote the regression test")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
    }

    // MARK: - done

    func testQuestDoneSetsStatusDone() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        try Quest.setQuestDone(root: root, questId: quest.id)
        let loaded = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertEqual(loaded.status, .done)
    }

    func testQuestDoneOnMissingIdFails() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertThrowsError(try Quest.setQuestDone(root: root, questId: "q-nope")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
    }

    func testSubDoneOnMissingSubIdFails() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        XCTAssertThrowsError(try Quest.subDone(root: root, questId: quest.id, subId: "q-nope-1")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownSubquest("q-nope-1"))
        }
    }
}

// MARK: - helpers

private func makeQuestRoot() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("tob-quests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}
