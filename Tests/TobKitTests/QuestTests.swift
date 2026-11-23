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

    // MARK: - quest-writes

    func testNoTempDebrisAfterWritesAndListIgnoresDotfiles() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        _ = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        _ = try Quest.log(root: root, questId: quest.id, note: "Wrote the regression test")
        try Quest.setQuestDone(root: root, questId: quest.id)

        let entries = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.nameKey, .isDirectoryKey], options: [.skipsHiddenFiles])
        let names = entries.map { $0.lastPathComponent }.sorted()
        XCTAssertFalse(names.contains { $0.contains(".tmp-") }, "temp debris survived: \(names)")

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, [quest.id])
    }

    func testLockTimeSweepRemovesDebrisInsideQuestDirectories() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")

        // Debris a killed process would leave: temp files sit next to their targets,
        // i.e. inside the quest dir and its subquests dir — never at the top level.
        let questDir = Quest.questFileURL(root: root, id: quest.id).deletingLastPathComponent()
        let subquestsDir = questDir.appendingPathComponent("subquests", isDirectory: true)
        try FileManager.default.createDirectory(at: subquestsDir, withIntermediateDirectories: true)
        try Data("debris".utf8).write(to: questDir.appendingPathComponent("quest.md.tmp-999-DEADBEAF"))
        try Data("debris".utf8).write(to: questDir.appendingPathComponent("handoff.md.tmp-999-DEADBEAF"))
        let subDebris = subquestsDir.appendingPathComponent("q-1-1.md.tmp-999-DEADBEAF")
        try Data("debris".utf8).write(to: subDebris)

        // Any locked operation sweeps the stale temp files.
        _ = try Quest.log(root: root, questId: quest.id, note: "sweep probe")

        XCTAssertFalse(FileManager.default.fileExists(atPath: questDir.appendingPathComponent("quest.md.tmp-999-DEADBEAF").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: questDir.appendingPathComponent("handoff.md.tmp-999-DEADBEAF").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: subDebris.path))
        // The real records survive the sweep.
        _ = try Quest.loadQuest(root: root, id: quest.id)
    }

    func testListQuestsSkipsDotfiles() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let dotfile = root.appendingPathComponent(".stray.md", isDirectory: false)
        try "stray".write(to: dotfile, atomically: true, encoding: .utf8)

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, [quest.id])
    }

    func testConcurrentLogAppendsBothLandOnHandoff() async throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")

        for _ in 0..<25 {
            // Both writers start before either is awaited, so the append race is real.
            try await withThrowingTaskGroup(of: String.self) { group in
                group.addTask {
                    try await Quest.log(root: root, questId: quest.id, note: "concurrent-line-a")
                }
                group.addTask {
                    try await Quest.log(root: root, questId: quest.id, note: "concurrent-line-b")
                }
                try await group.waitForAll()
            }

            let loaded = try Quest.loadQuest(root: root, id: quest.id)
            let note = loaded.handoffNote ?? ""
            XCTAssertTrue(note.contains("concurrent-line-a"))
            XCTAssertTrue(note.contains("concurrent-line-b"))
        }
    }

    func testConcurrentSubDoneBothLandOnSameQuest() async throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let first = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")
        let second = try Quest.addSubquest(root: root, questId: quest.id, goal: "Wire the fix", worker: "flint")

        for _ in 0..<25 {
            // Both writers start before either is awaited, so the done race is real.
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    try await Quest.subDone(root: root, questId: quest.id, subId: first.id)
                }
                group.addTask {
                    try await Quest.subDone(root: root, questId: quest.id, subId: second.id)
                }
                try await group.waitForAll()
            }

            let subs = try Quest.subs(of: quest.id, root: root)
            XCTAssertEqual(subs.map { $0.id }, [first.id, second.id])
            XCTAssertTrue(subs.allSatisfy { $0.status == .done })
        }

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.openSubquests, [])
    }

    func testBlockSetsStatusAndReasonThroughHandoffLoopAndList() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")

        XCTAssertThrowsError(try Quest.block(root: root, id: "q-nope", reason: "Waiting on Flint")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
        XCTAssertThrowsError(try Quest.block(root: root, id: quest.id, reason: "   ")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.invalidBlockedReason("   "))
        }

        try Quest.block(root: root, id: quest.id, reason: "Waiting on Flint")
        let loaded = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertEqual(loaded.status, .blocked)
        XCTAssertEqual(loaded.blockedReason, "Waiting on Flint")

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.blockedReason, "Waiting on Flint")
        XCTAssertEqual(handoff.quest.status, .blocked)

        let line = try Quest.loopLine(root: root, questId: quest.id)
        XCTAssertTrue(line.contains("blocked: Waiting on Flint"))

        let quests = try Quest.listQuests(root: root)
        XCTAssertEqual(quests.map { $0.id }, [quest.id])
        XCTAssertEqual(quests.first?.status, .blocked)
        XCTAssertEqual(quests.first?.blockedReason, "Waiting on Flint")

        try Quest.setQuestDone(root: root, questId: quest.id)
        let cleared = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertEqual(cleared.status, .done)
        XCTAssertNil(cleared.blockedReason)
    }

    func testBlockOnSubquestSetsBlockedAndDoneClearsIt() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let sub = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")

        try Quest.block(root: root, id: sub.id, reason: "Reviewer is on it")
        let blockedSub = try Quest.loadSub(questId: quest.id, subId: sub.id, root: root)
        XCTAssertEqual(blockedSub.status, .blocked)
        XCTAssertEqual(blockedSub.blockedReason, "Reviewer is on it")

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.openSubquests.map { $0.id }, [sub.id])

        try Quest.subDone(root: root, questId: quest.id, subId: sub.id)
        let clearedSub = try Quest.loadSub(questId: quest.id, subId: sub.id, root: root)
        XCTAssertEqual(clearedSub.status, .done)
        XCTAssertNil(clearedSub.blockedReason)
    }

    func testBlockRejectsReasonContainingNewlineAndKeepsRecord() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        try Quest.block(root: root, id: quest.id, reason: "Waiting on Flint")

        XCTAssertThrowsError(try Quest.block(root: root, id: quest.id, reason: "x\nstatus: done")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.invalidBlockedReason("x\nstatus: done"))
        }

        let loaded = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertEqual(loaded.status, .blocked)
        XCTAssertEqual(loaded.blockedReason, "Waiting on Flint")
    }

    func testBlockConcurrentWithSetQuestDoneKeepsFinalRecordCoherent() async throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        try Quest.log(root: root, questId: quest.id, note: "Wrote the regression test")

        for _ in 0..<10 {
            let before = try Quest.loadQuest(root: root, id: quest.id)

            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    try await Quest.setQuestDone(root: root, questId: quest.id)
                }
                group.addTask {
                    try await Quest.block(root: root, id: quest.id, reason: "Reviewer is on it")
                }
                try await group.waitForAll()
            }

            let loaded = try Quest.loadQuest(root: root, id: quest.id)
            XCTAssertTrue(loaded.status == .done || loaded.status == .blocked, "final status should be done or blocked, not torn: \(loaded.status.rawValue)")
            XCTAssertEqual(loaded.goal, before.goal)
            XCTAssertEqual(loaded.handoffNote, before.handoffNote)

            if loaded.status == .done {
                XCTAssertNil(loaded.blockedReason)
            } else {
                XCTAssertEqual(loaded.blockedReason, "Reviewer is on it")
            }
        }
    }

    func testSubOnSideQuestWorksAndLeavesSiblingUntouched() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let main = try Quest.newQuest(root: root, goal: "Drive the vault review")
        let side = try Quest.newQuest(root: root, goal: "Watch the downloads", kind: .side)
        let mainBefore = try Quest.loadQuest(root: root, id: main.id)
        let sideBefore = try Quest.loadQuest(root: root, id: side.id)
        let mainQuestBefore = try String(contentsOf: Quest.questFileURL(root: root, id: main.id), encoding: .utf8)
        let mainHandoffBefore = try String(contentsOf: Quest.handoffFileURL(root: root, id: main.id), encoding: .utf8)

        let sub = try Quest.addSubquest(root: root, questId: side.id, goal: "Check the diff", worker: "qwen")
        XCTAssertEqual(sub.id, "q-2-1")

        let subs = try Quest.subs(of: side.id, root: root)
        XCTAssertEqual(subs.map { $0.id }, [sub.id])

        let mainAfter = try Quest.loadQuest(root: root, id: main.id)
        XCTAssertEqual(mainAfter.goal, mainBefore.goal)
        XCTAssertEqual(mainAfter.status, mainBefore.status)
        XCTAssertEqual(mainAfter.kind, mainBefore.kind)

        let mainQuestAfter = try String(contentsOf: Quest.questFileURL(root: root, id: main.id), encoding: .utf8)
        let mainHandoffAfter = try String(contentsOf: Quest.handoffFileURL(root: root, id: main.id), encoding: .utf8)
        XCTAssertEqual(mainQuestAfter, mainQuestBefore)
        XCTAssertEqual(mainHandoffAfter, mainHandoffBefore)

        let sideAfter = try Quest.loadQuest(root: root, id: side.id)
        XCTAssertEqual(sideAfter.goal, sideBefore.goal)
        XCTAssertEqual(sideAfter.kind, sideBefore.kind)
        XCTAssertEqual(sideAfter.status, sideBefore.status)
    }

    func testLoopJSONDecodesToSnapshotMatchingRecords() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        let sub = try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the regression test", worker: "qwen")

        let json = try Quest.loopJSON(root: root, questId: quest.id)
        guard let data = json.data(using: .utf8) else { return XCTFail("loop --json did not encode") }
        let snapshot = try JSONDecoder().decode(QuestLoopSnapshot.self, from: data)
        XCTAssertEqual(snapshot.id, quest.id)
        XCTAssertEqual(snapshot.kind, .quest)
        XCTAssertEqual(snapshot.goal, "Fix the login bug")
        XCTAssertEqual(snapshot.status, .waiting)
        XCTAssertEqual(snapshot.openSubquests.count, 1)
        XCTAssertEqual(snapshot.openSubquests.first?.id, sub.id)
        XCTAssertEqual(snapshot.openSubquests.first?.goal, "Write the regression test")
        XCTAssertEqual(snapshot.openSubquests.first?.worker, "qwen")
        XCTAssertEqual(snapshot.openSubquests.first?.status, Substatus.open.rawValue)

        XCTAssertThrowsError(try Quest.loopJSON(root: root, questId: "q-nope")) { error in
            XCTAssertEqual(error as? QuestError, QuestError.unknownQuest("q-nope"))
        }
    }

    func testOldQuestRecordFixtureReadsBackUnchanged() throws {
        let root = try makeQuestRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fixture = """
        ---
        id: q-2
        kind: side
        goal: `tob quest` never loses a write when several agents run it at once (new, sub, log)
        status: waiting
        created: 2026-11-22T22:11:40Z
        ---

        # Quest q-2
        """

        let dir = root.appendingPathComponent("q-2", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try fixture.write(to: Quest.questFileURL(root: root, id: "q-2"), atomically: true, encoding: .utf8)
        try "No handoff yet.\n".write(to: Quest.handoffFileURL(root: root, id: "q-2"), atomically: true, encoding: .utf8)

        let loaded = try Quest.loadQuest(root: root, id: "q-2")
        XCTAssertEqual(loaded.id, "q-2")
        XCTAssertEqual(loaded.kind, .side)
        XCTAssertEqual(loaded.goal, "`tob quest` never loses a write when several agents run it at once (new, sub, log)")
        XCTAssertEqual(loaded.status, .waiting)
        XCTAssertNotNil(Quest.date(from: "2026-11-22T22:11:40Z"))
    }
}

// MARK: - helpers

private func makeQuestRoot() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("tob-quests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}
