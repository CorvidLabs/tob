import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
@testable import TobKit

/// Quest q-18 (character panel v0): the pure evidence computation, the tolerant
/// scorecard decoder, the panel renderer and the `tob agent status` handler.
final class CharacterTests: XCTestCase {

    /// The scorecard file tracked in this repo (`docs/evidence/flint-scores.jsonl`),
    /// resolved from the repo root via `#filePath` (test file → TobKitTests →
    /// Tests → root), not from a machine-specific home directory.
    private static let realScorecard = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("docs/evidence/flint-scores.jsonl", isDirectory: false)

    /// The repo root that `realScorecard` resolves under: the default scorecard
    /// path (`kit.tobWorkspace/docs/evidence/flint-scores.jsonl`) points here via
    /// `TOB_WORKSPACE` so roster runs don't depend on a machine-specific home.
    private static let repoRoot = realScorecard
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    // MARK: - tolerant scorecard decoding

    func testScorecardRowDecodesNullAbsentAndExtraFields() throws {
        // A row whose scores block is null decodes with nil scores; a row with no
        // scores key decodes with nil scores too; unknown extra fields are ignored.
        let nullScores = """
        {"ts": "2026-11-20 20:30", "role": "reviewer", "task": "review R1 (#278)", "repo": "chough (test clone)", "scores": null}
        """
        let absentScores = """
        {"ts": "2026-11-20 21:25", "role": "worker", "task": "/ticket 278 (worker)", "scores": {"chough": 10, "code": 80, "gates_safety": 95, "future_extra": 7}}
        """
        let noScoresKey = """
        {"ts": "2026-11-21 00:40", "role": "worker", "task": "tob guide models", "notes": "future top-level field ignored", "future_top_level": 42}
        """

        let nullRow = try decodeLine(nullScores)
        XCTAssertNil(nullRow.scores, "a null scores block decodes as nil")
        XCTAssertEqual(nullRow.role, "reviewer")

        let absentRow = try decodeLine(absentScores)
        XCTAssertEqual(absentRow.scores?.chough, 10)
        XCTAssertEqual(absentRow.scores?.code, 80)
        XCTAssertEqual(absentRow.scores?.gatesSafety, 95)
        XCTAssertNil(absentRow.scores?.reviewAccuracy, "unknown extra fields are ignored, not fatal")

        let noScoresRow = try decodeLine(noScoresKey)
        XCTAssertNil(noScoresRow.scores, "an absent scores key decodes as nil")
        XCTAssertEqual(noScoresRow.task, "tob guide models")
    }

    // MARK: - level formula

    func testLevelFormulaFloorSqrtOfMaxZeroXpOverHundred() {
        XCTAssertEqual(CharacterMath.level(forXp: 0), 0)
        XCTAssertEqual(CharacterMath.level(forXp: 85), 0, "Flint's worked example: xp 85 is level 0")
        XCTAssertEqual(CharacterMath.level(forXp: 400), 2)
        XCTAssertEqual(CharacterMath.level(forXp: 900), 3)
        XCTAssertEqual(CharacterMath.level(forXp: 10_000), 10)
        XCTAssertEqual(CharacterMath.level(forXp: -100), 0, "the max(0, ·) clamp keeps a negative total from going NaN")
    }

    func testXpNextIsTheNextLevelThreshold() {
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 0), 100)
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 2), 900)
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 3), 1600)
    }

    // MARK: - awards, skills, stats

    func testCharacterStateComputesXpFromCompletionAndReviewerAwards() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = [
            ScorecardRow(ts: "2026-11-21 10:05", role: "worker", task: "#55 worker: code and tests for the approved scope", scores: ScorecardScores(chough: 60, code: 85, gatesSafety: 95)),
            ScorecardRow(ts: "2026-11-20 21:25", role: "worker", task: "/ticket 278 (worker)", scores: ScorecardScores(chough: 10, code: 80)),
            ScorecardRow(ts: "2026-11-20 20:30", role: "reviewer", task: "review R1 (#278)", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 65)),
            ScorecardRow(ts: "2026-11-20 21:10", role: "reviewer", task: "review R2 (#269)", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 44)),
            ScorecardRow(ts: "2026-11-21 01:25", role: "reviewer", task: "round 1: review of Inkling's writing", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 70)),
        ]
        let state = CharacterCompute.state(
            character: flint,
            rows: rows,
            source: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: rows.count)
        )
        XCTAssertEqual(state.xp, 85, "1 completion x 40 + 3 reviewer verdicts x 15 = 85 (the chough-10 row earns nothing)")
        XCTAssertEqual(state.level, 0)
        XCTAssertEqual(state.xpNext, 100)
        XCTAssertEqual(state.tasksCompleted, 1)
    }

    func testWorkerRowWithoutChoughOrBelowFiftyEarnsNothing() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = [
            ScorecardRow(role: "worker", task: "/ticket 278 (worker)", scores: ScorecardScores(chough: 10, code: 80)),
            ScorecardRow(role: "worker", task: "tob guide models", scores: ScorecardScores(code: 85)),
        ]
        let state = CharacterCompute.state(character: flint, rows: rows, source: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: rows.count))
        XCTAssertEqual(state.xp, 0)
        XCTAssertEqual(state.tasksCompleted, 0)
        XCTAssertEqual(state.level, 0)
    }

    func testSkillBandsAtEveryBoundary() {
        XCTAssertEqual(CharacterMath.skillLevel(mean: 49, rowCount: 3), 1)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 50, rowCount: 3), 2)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 64, rowCount: 3), 2)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 65, rowCount: 3), 3)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 74, rowCount: 3), 3)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 75, rowCount: 3), 4)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 89, rowCount: 3), 4)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 90, rowCount: 3), 5)
        XCTAssertEqual(CharacterMath.skillLevel(mean: nil, rowCount: 0), 0)
    }

    func testSkillCapsBelowThreeRowsAndKeepsAnnotation() {
        let capped = CharacterSkill(name: "writing", level: CharacterMath.skillLevel(mean: 90, rowCount: 2), mean: 90, rowCount: 2, capped: true)
        XCTAssertEqual(capped.level, 2)
        XCTAssertEqual(capped.capAnnotation, "capped, n=2")

        let single = CharacterSkill(name: "code", level: CharacterMath.skillLevel(mean: 95, rowCount: 1), mean: 95, rowCount: 1, capped: true)
        XCTAssertEqual(single.level, 2)
        XCTAssertEqual(single.capAnnotation, "capped, n=1")

        // The cap is a ceiling, never a floor: a low mean keeps its own lower
        // band instead of being lifted to level 2.
        XCTAssertEqual(CharacterMath.skillLevel(mean: 40, rowCount: 1), 1)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 49.9, rowCount: 2), 1)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 64, rowCount: 2), 2)
        XCTAssertEqual(CharacterMath.skillLevel(mean: 90, rowCount: 1), 2)
    }

    func testProcessSkillPoolsChoughSpecsyncGatesMeans() {
        // The design appendix: chough 35.0 (2 values), specsync 36.7 (3), gates 98.9 (9)
        // pooled over 14 values -> mean 76.4 -> level 4.
        var values: [Double] = [35, 35, 36.7, 36.7, 36.7, 98.9, 98.9, 98.9, 98.9, 98.9, 98.9, 98.9, 98.9, 98.9]
        XCTAssertEqual(values.count, 14)
        XCTAssertEqual(CharacterMath.rounded(CharacterMath.mean(values) ?? 0, to: 1), 76.4)
        XCTAssertEqual(CharacterMath.skillLevel(mean: CharacterMath.rounded(CharacterMath.mean(values) ?? 0, to: 1), rowCount: 14), 4)
    }

    func testStatsReviewAccuracyIsMeanOverHundredAndOthersAreUnknown() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = [
            ScorecardRow(ts: "2026-11-20 20:30", role: "reviewer", task: "review R1 (#278)", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 65)),
            ScorecardRow(ts: "2026-11-20 21:10", role: "reviewer", task: "review R2 (#269)", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 44)),
            ScorecardRow(ts: "2026-11-21 01:25", role: "reviewer", task: "round 1: review of Inkling's writing", scores: ScorecardScores(gatesSafety: 100, reviewAccuracy: 70)),
        ]
        let state = CharacterCompute.state(
            character: flint,
            rows: rows,
            source: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: rows.count)
        )
        let reviewStat = state.stats.first { $0.name == "review_accuracy" }
        let reviewValue = reviewStat?.value ?? 0
        XCTAssertEqual(reviewValue, 0.6, "review_accuracy is the reviewer mean over 100")
        XCTAssertEqual(reviewStat?.provenance.count, 1)
        for stat in state.stats where stat.name != "review_accuracy" {
            XCTAssertNil(stat.value, "\(stat.name) is unknown without evidence")
            XCTAssertTrue(stat.provenance.isEmpty, "\(stat.name) has no evidence provenance in v0")
        }
    }

    func testNoEvidenceCharacterRendersUnknownStatsAndZeroXp() {
        let qwen = Character(id: "qwen38", displayName: "Qwen3.8 27B", glyph: "🌙", modelId: "omlx/Qwen3.8-27B-oQ6e-mtp", seat: "qwen")
        let state = CharacterCompute.state(character: qwen, rows: [], source: CharacterSource(scorecardPath: "/tmp/qwen38-scores.jsonl", rowCount: 0))
        XCTAssertEqual(state.level, 0)
        XCTAssertEqual(state.xp, 0)
        XCTAssertEqual(state.xpNext, 100)
        XCTAssertTrue(state.skills.isEmpty || state.skills.allSatisfy { $0.level == 0 })
        XCTAssertTrue(state.stats.allSatisfy { $0.value == nil })
    }

    // MARK: - real path: the real scorecard file reproduces the design appendix

    func testRealScorecardFileReproducesDesignAppendix() throws {
        let url = Self.realScorecard
        let rows = try CharacterEvidence.loadScorecardRows(from: url)
        XCTAssertEqual(rows.count, 9, "the real scorecard file holds the 9 Flint rows")
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let state = CharacterCompute.state(character: flint, rows: rows, source: CharacterSource(scorecardPath: url.path, rowCount: rows.count))

        XCTAssertEqual(state.name, "flint")
        XCTAssertEqual(state.level, 0)
        XCTAssertEqual(state.xp, 85, "1 completion x 40 + 3 reviewer verdicts x 15")
        XCTAssertEqual(state.xpNext, 100)
        XCTAssertEqual(state.tasksCompleted, 1)

        let code = state.skills.first { $0.name == "code" }
        XCTAssertEqual(code?.level, 4)
        XCTAssertEqual(code?.mean, 86.6)
        XCTAssertEqual(code?.rowCount, 5)

        let review = state.skills.first { $0.name == "review" }
        XCTAssertEqual(review?.level, 2)
        XCTAssertEqual(review?.mean, 59.7)
        XCTAssertEqual(review?.rowCount, 3)

        let process = state.skills.first { $0.name == "process" }
        XCTAssertEqual(process?.level, 4)
        XCTAssertEqual(process?.mean, 76.4)
        XCTAssertEqual(process?.rowCount, 14)

        let writing = state.skills.first { $0.name == "writing" }
        XCTAssertEqual(writing?.level, 2)
        XCTAssertEqual(writing?.capped, true)
        XCTAssertEqual(writing?.capAnnotation, "capped, n=2")

        let testing = state.skills.first { $0.name == "testing" }
        XCTAssertEqual(testing?.level, 0)

        let reviewStat = state.stats.first { $0.name == "review_accuracy" }
        XCTAssertEqual(reviewStat?.value ?? 0, 0.6)
        XCTAssertNil(state.stats.first { $0.name == "test_pass_rate" }?.value)
        XCTAssertNil(state.stats.first { $0.name == "gate_discipline" }?.value)
        XCTAssertNil(state.stats.first { $0.name == "throughput_tok_s" }?.value)
        XCTAssertEqual(state.sources.rowCount, 9)
        XCTAssertTrue(state.sources.scorecardPath.contains("flint-scores.jsonl"))
    }

    // MARK: - rendering

    func testRosterLineFormat() {
        let state = CharacterState(
            name: "flint", level: 0, xp: 85, xpNext: 100,
            skills: [], stats: [], tasksCompleted: 1,
            sources: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 9)
        )
        XCTAssertEqual(CharacterPanelRenderer.rosterLine(for: state), "FLINT Lv 0 · 85/100 xp")
    }

    func testPanelLinesKeepSkillsStatsPartyLogAndProvenance() {
        let state = CharacterState(
            name: "flint", level: 0, xp: 85, xpNext: 100,
            skills: [CharacterSkill(name: "code", level: 4, mean: 86.6, rowCount: 5, capped: false)],
            stats: [CharacterStat(name: "review_accuracy", value: 0.6, provenance: ["/tmp/flint-scores.jsonl"])],
            tasksCompleted: 1,
            sources: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 9)
        )
        let lines = CharacterPanelRenderer.panelLines(for: state, party: CharacterPartyLine(questId: nil, memberIds: []), log: "round-1: scored tasks", stale: false)
        XCTAssertEqual(lines.count, 6, "roster, skills, stats, provenance, party, log")
        XCTAssertTrue(lines[0].contains("FLINT Lv 0 · 85/100 xp"))
        XCTAssertTrue(lines[1].contains("├─ skills"))
        XCTAssertTrue(lines[2].contains("├─ stats"))
        XCTAssertTrue(lines[3].contains("provenance: /tmp/flint-scores.jsonl"))
        XCTAssertTrue(lines[4].contains("├─ party"))
        XCTAssertTrue(lines[5].contains("└─ log"))
    }

    func testAsciiRenderHasNoNonASCIIBytesAndUsesAsciiBarsAndEdges() {
        let state = CharacterState(
            name: "flint", level: 0, xp: 85, xpNext: 100,
            skills: [CharacterSkill(name: "code", level: 4, mean: 86.6, rowCount: 5, capped: false)],
            stats: [CharacterStat(name: "review_accuracy", value: 0.6, provenance: ["/tmp/flint-scores.jsonl"])],
            tasksCompleted: 1,
            sources: CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 9)
        )
        let lines = CharacterPanelRenderer.panelLines(for: state, party: CharacterPartyLine(questId: nil, memberIds: []), log: nil, ascii: true, stale: false)
        let text = lines.joined(separator: "\n")
        let data = text.data(using: .utf8) ?? Data()
        XCTAssertEqual(data.count, text.count, "the ascii render must stay inside ASCII bytes")
        XCTAssertFalse(text.contains("█"))
        XCTAssertFalse(text.contains("⚒"))
        XCTAssertTrue(text.contains("#"))
        XCTAssertTrue(text.contains("+"))
        XCTAssertTrue(text.contains("|"))
        XCTAssertFalse(text.contains("⚠"))
        let asciiified = CharacterPanelRenderer.asciiify("├─ stats    review-accuracy 60% · tests n/a")
        XCTAssertTrue(asciiified.utf8.allSatisfy { $0 < 128 }, "the ascii translation must stay inside ASCII bytes: \(asciiified)")
    }

    // MARK: - `tob agent status` handler: real path through the real handler

    func testAgentStatusPanelRendersRosterSkillStatsPartyLogFromRealScorecard() async throws {
        let url = Self.realScorecard
        let output = try await withEnv(["LC_ALL": "en_US.UTF-8"]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path])
        }
        XCTAssertTrue(output.contains("FLINT Lv 0 · 85/100 xp"), "roster line: \(output)")
        XCTAssertTrue(output.contains("├─ skills"))
        XCTAssertTrue(output.contains("provenance: \(url.path)"), "provenance list under stats: \(output)")
        XCTAssertTrue(output.contains("├─ party"))
        XCTAssertTrue(output.contains("└─ log"))
    }

    func testAgentStatusJSONDecodesToCharacterPanelJSON() async throws {
        let url = Self.realScorecard
        let output = try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--json"])
        let data = output.data(using: .utf8) ?? Data()
        let payload = try JSONDecoder().decode(CharacterPanelJSON.self, from: data)
        XCTAssertEqual(payload.characters.count, 1)
        let entry = payload.characters[0]
        XCTAssertEqual(entry.name, "flint")
        XCTAssertEqual(entry.level, 0)
        XCTAssertEqual(entry.xp, 85)
        XCTAssertEqual(entry.xpNext, 100)
        XCTAssertEqual(entry.sources.rowCount, 9)
        XCTAssertTrue(entry.sources.scorecardPath.contains("flint-scores.jsonl"))
        XCTAssertEqual(entry.skills.first { $0.name == "code" }?.level, 4)
    }

    func testAgentStatusUnknownPanelAndMissingScorecardExitNonZero() async throws {
        do {
            _ = try await runAgentStatusCapture(["--panel", "nobody"])
            return XCTFail("`tob agent status --panel nobody` must exit non-zero")
        } catch {
            guard let code = error as? ExitCode else {
                return XCTFail("the unknown-panel run must fail with ExitCode, got \(error)")
            }
            XCTAssertEqual(code.rawValue, 1)
        }

        do {
            _ = try await runAgentStatusCapture(["--panel", "flint", "--scorecard", "/nope/missing-flint-scores.jsonl"])
            return XCTFail("`tob agent status` with a missing scorecard must exit non-zero")
        } catch {
            guard let code = error as? ExitCode else {
                return XCTFail("the missing-scorecard run must fail with ExitCode, got \(error)")
            }
            XCTAssertEqual(code.rawValue, 1)
        }
    }

    // MARK: - party line

    func testAgentStatusPartyFromQuestStoreWithTwoWorkers() async throws {
        let questRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-quests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: questRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: questRoot) }

        let quest = try Quest.newQuest(root: questRoot, goal: "Character panel v0 implementation")
        _ = try Quest.addSubquest(root: questRoot, questId: quest.id, goal: "Render the roster", worker: "qwen")
        _ = try Quest.addSubquest(root: questRoot, questId: quest.id, goal: "Render the panel", worker: "flint")

        let url = Self.realScorecard
        // TOB_QUESTS is restored to its previous value afterwards (unset when it
        // was unset), never left behind as an empty string.
        let output = try await withEnv(["TOB_QUESTS": questRoot.path]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path])
        }
        XCTAssertTrue(output.contains("party: \(quest.id)"), "flint joins the two-worker party: \(output)")

        let glmOutput = try await withEnv(["TOB_QUESTS": questRoot.path]) {
            try await runAgentStatusCapture(["--panel", "glm53", "--scorecard", url.path])
        }
        XCTAssertTrue(glmOutput.contains("party: none"), "glm53 (seat none) never joins a party: \(glmOutput)")
    }

    // MARK: - locale fallback, read-only store, stale markers

    func testAgentStatusNonUTF8LocaleFallsBackToAscii() async throws {
        let panel = try await withEnv(["LC_ALL": "C"]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
        }
        XCTAssertTrue(panel.utf8.allSatisfy { $0 < 128 }, "panel under LC_ALL=C must contain no non-ASCII bytes: \(panel)")
        XCTAssertTrue(panel.contains("FLINT Lv"), "the roster line still renders: \(panel)")

        let roster = try await withEnv(["LC_ALL": "C", "TOB_WORKSPACE": Self.repoRoot.path]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(roster.utf8.allSatisfy { $0 < 128 }, "roster under LC_ALL=C must contain no non-ASCII bytes: \(roster)")
    }

    func testAgentStatusIsReadOnlyOverTheCharacterStore() async throws {
        let storeRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-store-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: storeRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: storeRoot) }

        // One stored block in the store.
        let stored = CharacterStoredBlock(computed: "2026-11-21T00:00:00Z", level: 9, xp: 500, xpNext: 3600, skills: nil, stats: nil, tasksCompleted: 7)
        try JSONEncoder().encode(stored).write(to: storeRoot.appendingPathComponent("flint.json", isDirectory: false))

        struct Entry: Equatable { let name: String; let size: Int64; let mtime: Date }
        func snapshot() throws -> [Entry] {
            let urls = try FileManager.default.contentsOfDirectory(at: storeRoot, includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey])
            return try urls.map { url -> Entry in
                let values = try url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
                return Entry(name: url.lastPathComponent, size: Int64(values.fileSize ?? -1), mtime: values.contentModificationDate ?? .distantPast)
            }.sorted { $0.name < $1.name }
        }

        let before = try snapshot()
        _ = try await withEnv(["TOB_CHARACTERS": storeRoot.path, "TOB_WORKSPACE": Self.repoRoot.path]) {
            _ = try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
            return try await runAgentStatusCapture([])
        }
        let after = try snapshot()
        XCTAssertEqual(before, after, "agent status must create, modify or delete nothing in the character store")
    }

    func testAgentStatusPanelShowsStaleMarkerWhenStoredBlockDiffers() async throws {
        let storeRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-store-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: storeRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: storeRoot) }

        // A stored block that drifts from the fresh computation (level 9, and no
        // `computed` timestamp, so only the differsFrom trigger can fire).
        let stored = CharacterStoredBlock(computed: nil, level: 9, xp: 500, xpNext: 3600, skills: nil, stats: nil, tasksCompleted: 7)
        try JSONEncoder().encode(stored).write(to: storeRoot.appendingPathComponent("flint.json", isDirectory: false))

        let output = try await withEnv(["LC_ALL": "en_US.UTF-8", "TOB_CHARACTERS": storeRoot.path]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
        }
        XCTAssertTrue(output.contains("⚠"), "a drifting stored block must mark the panel stale: \(output)")
        XCTAssertTrue(output.contains("stale"), "the stale line names the drift: \(output)")
    }

    func testAgentStatusPanelShowsStaleMarkerWhenComputedOlderThanNewestRow() async throws {
        let storeRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-store-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: storeRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: storeRoot) }

        // A stored block identical to the fresh computation, but computed long
        // before the newest scorecard row (2026-11-21).
        let rows = try CharacterEvidence.loadScorecardRows(from: Self.realScorecard)
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let state = CharacterCompute.state(character: flint, rows: rows, source: CharacterSource(scorecardPath: Self.realScorecard.path, rowCount: rows.count))
        let stored = CharacterStoredBlock(
            computed: "2020-01-01T00:00:00Z",
            level: state.level,
            xp: state.xp,
            xpNext: state.xpNext,
            skills: state.skills,
            stats: state.stats,
            tasksCompleted: state.tasksCompleted
        )
        XCTAssertFalse(stored.differsFrom(state), "the block matches the fresh computation; only its timestamp is stale")
        try JSONEncoder().encode(stored).write(to: storeRoot.appendingPathComponent("flint.json", isDirectory: false))

        let output = try await withEnv(["LC_ALL": "en_US.UTF-8", "TOB_CHARACTERS": storeRoot.path]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
        }
        XCTAssertTrue(output.contains("⚠"), "a computed-older-than-newest-row block must mark the panel stale: \(output)")
        XCTAssertTrue(output.contains("stale"), "the stale line names the drift: \(output)")
    }

    // MARK: - helpers

    /// Run `body` with each env var set to its value (or unset when nil),
    /// restoring every previous value afterwards — an unset variable comes back
    /// unset, not empty.
    private func withEnv(_ vars: [String: String?], _ body: () async throws -> String) async throws -> String {
        var saved: [String: String?] = [:]
        for (name, value) in vars {
            saved[name] = getenv(name).map { String(cString: $0) }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in saved {
                if let value { setenv(name, value, 1) } else { unsetenv(name) }
            }
        }
        return try await body()
    }

    private func decodeLine(_ line: String) throws -> ScorecardRow {
        guard let data = line.data(using: .utf8) else { throw NSError(domain: "test", code: 1) }
        return try JSONDecoder().decode(ScorecardRow.self, from: data)
    }

    private func runAgentStatusCapture(_ arguments: [String]) async throws -> String {
        var command = try AgentStatus.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    /// Run `body` with stdout redirected into a pipe and return what it printed.
    /// Restores stdout and closes the pipe fds on every path, including throws.
    /// The read starts only after `body` returns, so output beyond the pipe
    /// buffer (~64 KB) would block; fine for these small panels.
    private func captureStdout(_ body: () async throws -> Void) async throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        fflush(stdout)
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        defer {
            dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            if fds[1] != -1 { close(fds[1]) }
            if fds[0] != -1 { close(fds[0]) }
        }
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        do {
            try await body()
            fflush(stdout)
            // readDataToEndOfFile only reaches EOF when every writer of the pipe
            // is closed — and both fd 1 (dup2'd above) and fds[1] are writers in
            // this very process. Restore the real stdout and close the write
            // ends before reading, or the read blocks forever.
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            fds[1] = -1 // already closed: the defer must not close it a second time
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }
}
