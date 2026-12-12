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

    /// The historical Flint scorecard tracked in this repo
    /// (`docs/evidence/flint-scores.jsonl` — the 9 bake-off rows the design
    /// appendix reproduces; the DEFAULT scorecards are one per seated character,
    /// `<workspace>/docs/evidence/<seat>-scores.jsonl`),
    /// resolved from the repo root via `#filePath` (test file → TobKitTests →
    /// Tests → root), not from a machine-specific home directory.
    private static let realScorecard = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("docs/evidence/flint-scores.jsonl", isDirectory: false)

    /// The repo root that `realScorecard` resolves under: the default scorecard
    /// directory (`kit.tobWorkspace/docs/evidence/<seat>-scores.jsonl`) differs; this file points here via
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
        XCTAssertEqual(state.level, 2, "85 xp on the default classic curve is level 2 (threshold 83)")
        XCTAssertEqual(state.xpNext, 174)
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
        XCTAssertEqual(state.level, 1, "0 xp on the classic curve is still level 1 (level 1 begins at 0)")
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
        XCTAssertEqual(reviewStat?.provenance, [
            "scorecard:/tmp/flint-scores.jsonl:1:2026-11-20 20:30",
            "scorecard:/tmp/flint-scores.jsonl:2:2026-11-20 21:10",
            "scorecard:/tmp/flint-scores.jsonl:3:2026-11-21 01:25",
        ], "review_accuracy cites the three contributor rows (1-based, row ts)")
        for stat in state.stats where stat.name != "review_accuracy" {
            XCTAssertNil(stat.value, "\(stat.name) is unknown without evidence")
            XCTAssertTrue(stat.provenance.isEmpty, "\(stat.name) unknown means an empty list")
        }
    }

    func testNoEvidenceCharacterRendersUnknownStatsAndZeroXp() {
        let qwen = Character(id: "qwen38", displayName: "Qwen3.8 27B", glyph: "🌙", modelId: "omlx/Qwen3.8-27B-oQ6e-mtp", seat: "qwen")
        let state = CharacterCompute.state(character: qwen, rows: [], source: CharacterSource(scorecardPath: "/tmp/qwen38-scores.jsonl", rowCount: 0))
        XCTAssertEqual(state.level, 1, "0 xp on the default classic curve is level 1")
        XCTAssertEqual(state.xp, 0)
        XCTAssertEqual(state.xpNext, 83)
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
        XCTAssertEqual(state.level, 2, "85 xp on the default classic curve is level 2")
        XCTAssertEqual(state.xp, 85, "1 completion x 40 + 3 reviewer verdicts x 15")
        XCTAssertEqual(state.xpNext, 174)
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
        XCTAssertTrue(lines[3].contains("review_accuracy: /tmp/flint-scores.jsonl"), "the provenance line names its stat: \(lines[3])")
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
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path])
        }
        XCTAssertTrue(output.contains("FLINT Lv 2 · 85/174 xp"), "roster line: \(output)")
        XCTAssertTrue(output.contains("├─ skills"))
        XCTAssertTrue(output.contains("review_accuracy: scorecard:\(url.path):1:2026-11-20 20:30, scorecard:\(url.path):2:2026-11-20 21:10, scorecard:\(url.path):7:2026-11-21 01:25"), "row-level citations under stats: \(output)")
        XCTAssertTrue(output.contains("tasks_completed: scorecard:\(url.path):8:2026-11-21 10:05"), "tasks_completed cites the completion row: \(output)")
        XCTAssertTrue(output.contains("├─ party"))
        XCTAssertTrue(output.contains("└─ log"))
    }

    func testAgentStatusSeatNameSelectsTheNamedPanelWithoutAName() async throws {
        // agent-safety-1 scope 4: `tob agent status <seat>` — the positional seat
        // name selects the named character panel (the roster view is `tob agent
        // status` with no seat), and the driving commands take the seat the same
        // name-first way.
        let url = Self.realScorecard
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["flint", "--scorecard", url.path])
        }
        XCTAssertTrue(output.contains("FLINT Lv 2 · 85/174 xp"), "the seat name selects the flint panel: \(output)")
        XCTAssertTrue(output.contains("├─ skills"))
        XCTAssertTrue(output.contains("└─ log"))
    }

    /// F4 (agent-safety-2): a fresh machine — empty HOME, no default scorecard,
    /// no ledger — renders the roster and exits 0; the missing default
    /// scorecard is an empty state, never an error.
    func testAgentStatusOnAFreshMachineRendersTheRosterAndExitsZero() async throws {
        let emptyHome = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-fresh-home-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: emptyHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyHome) }
        let output = try await withEnv([
            "HOME": emptyHome.path,
            "TOB_CONFIG_HOME": try xpNoNamesConfigHome(),
            "TOB_SEATS": try flintSeatsConfig(),
            "TOB_LEDGER": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("missing-ledger").path,
            "TOB_CHARACTERS": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("characters").path,
            "TOB_QUESTS": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("quests").path,
        ]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(output.contains("FLINT"), "roster renders on a fresh machine: \(output)")
    }

    /// Sweep fix 2026-12-05 (checker round 3): a verb-led agent form that
    /// falls through to the roster view refuses with ExitCode(1) instead of
    /// silently rendering the roster (TOB-6). `tob agent party` was once
    /// documented and must never fall through; `tob agent council` points at
    /// `tob council party`. send/stop/do are REGISTERED subcommands (they
    /// parse-error before Agent.run), so they are not asserted here. Bare
    /// `tob agent status` KEEPS working: it renders the roster (REQ-core-31/36).
    func testAgentVerbLedUnknownFormsRefuseInsteadOfRenderingTheRoster() async throws {
        for verb in ["party", "council"] {
            do {
                _ = try await withEnv([:]) {
                    try await runAgentStatusCaptureNoNormalize([verb])
                }
                XCTFail("tob agent \(verb) should refuse, not render the roster")
            } catch let e as ExitCode {
                XCTAssertEqual(e, ExitCode(1), "tob agent \(verb) refuses with exit 1")
            } catch {
                XCTFail("expected the ExitCode(1) refusal for \(verb), got \(error)")
            }
        }
    }

    /// The positive guard: bare `tob agent status` renders the roster and does
    /// not throw (REQ-core-31/36) — pins the regression the earlier head had.
    func testBareAgentStatusStillRendersTheRosterAndExitsZero() async throws {
        let emptyHome = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-fresh-home-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: emptyHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyHome) }
        let output = try await withEnv([
            "HOME": emptyHome.path,
            "TOB_CONFIG_HOME": try xpNoNamesConfigHome(),
            "TOB_SEATS": try flintSeatsConfig(),
            "TOB_LEDGER": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("missing-ledger").path,
            "TOB_CHARACTERS": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("characters").path,
            "TOB_QUESTS": URL(fileURLWithPath: emptyHome.path).appendingPathComponent("quests").path,
        ]) {
            try await runAgentStatusCaptureNoNormalize(["status"])
        }
        XCTAssertTrue(output.contains("FLINT"), "bare tob agent status renders the roster: \(output)")
    }

    /// Dogfood Finding 1 (2026-12-11, MINOR): with the roster empty and
    /// TOB_SEATS overriding the seats path, the empty-roster message must name
    /// the OVERRIDE path actually consulted — the pre-fix code printed the
    /// hardcoded default config-home path while the roster load read the
    /// override (REQ-core-27; 'tob daemon status' already got this right).
    func testAgentStatusEmptyRosterMessageNamesTheSeatsOverridePath() async throws {
        let seatsURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-q13-missing-seats-\(UUID().uuidString)", isDirectory: false)
        // The override file does not exist: an honest empty roster (REQ-core-27).
        let output = try await withEnv([
            "TOB_SEATS": seatsURL.path,
            "TOB_CONFIG_HOME": try xpNoNamesConfigHome(),
        ]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(
            output.contains("no seats configured at \(seatsURL.path)"),
            "the empty-roster pointer names the resolved TOB_SEATS path: \(output)"
        )
        XCTAssertFalse(
            output.contains(".config/tob/tob.toml"),
            "the pointer never names the hardcoded default while TOB_SEATS is set: \(output)"
        )
    }

    /// Dogfood Finding 1 (2026-12-11, MINOR), the TOB_CONFIG_HOME half:
    /// without TOB_SEATS the pointer must name the config home actually
    /// consulted, so an overridden config home moves the named path with it
    /// (REQ-core-27).
    func testAgentStatusEmptyRosterMessageNamesTheConfigHomeOverridePath() async throws {
        let configHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-q13-config-home-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: configHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: configHome) }
        try "[names]\n".write(to: configHome.appendingPathComponent("xp.toml", isDirectory: false), atomically: true, encoding: .utf8)
        let expectedSeatsPath = configHome.appendingPathComponent("tob.toml", isDirectory: false).path
        // TOB_SEATS explicitly unset: the config home is the only override.
        let output = try await withEnv([
            "TOB_CONFIG_HOME": configHome.path,
            "TOB_SEATS": nil,
        ]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(
            output.contains("no seats configured at \(expectedSeatsPath)"),
            "the empty-roster pointer names the resolved TOB_CONFIG_HOME path: \(output)"
        )
        XCTAssertFalse(
            output.contains(".config/tob/tob.toml"),
            "the pointer never names the hardcoded default while TOB_CONFIG_HOME is set: \(output)"
        )
    }

    private func runAgentStatusCaptureNoNormalize(_ arguments: [String]) async throws -> String {
        let command = try Agent.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    /// F5 (agent-safety-2): the panel runs the same hash-chain verify
    /// `tob ledger verify` runs; the marker says hash chain verified when it
    /// passes and unverified when it does not.
    func testAgentStatusPanelMarkerReflectsLedgerVerifyResult() async throws {
        let url = Self.realScorecard
        let ledgerDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-panel-ledger-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerDir) }
        // A seeded ledger: one honest row appended through the tob-only writer.
        let ledger = EvidenceLedger(env: nil, home: ledgerDir)
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "test", evidence: "test", workItem: "test-1")
        let output = try await withEnv([
            "TOB_CONFIG_HOME": try xpNoNamesConfigHome(),
            "TOB_SEATS": try flintSeatsConfig(),
            "TOB_LEDGER": ledgerDir.appendingPathComponent(".local/share/tob/ledger").path,
        ]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(output.contains("hash chain verified"), "verified marker on a seeded ledger (roster view): \(output)")
        XCTAssertFalse(output.contains("· unverified ·"), "verify-passing ledger must not read unverified: \(output)")
    }

    /// F5's honest-unverified path: a TAMPERED chain keeps the rows visible —
    /// the panel renders the events next to the "unverified" marker instead of
    /// erasing the ledger from the panel (pre-fix: one shared catch cleared the
    /// events, so a tampered ledger looked absent and exit stayed 0 silently).
    func testAgentStatusTamperedLedgerKeepsRowsVisibleWithUnverifiedMarker() async throws {
        let url = Self.realScorecard
        let ledgerDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-panel-tampered-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerDir) }
        let ledger = EvidenceLedger(env: nil, home: ledgerDir)
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "honest row", evidence: "test", workItem: "test-1")
        // Tamper: rewrite the recorded row's claim in place, breaking the chain.
        let eventsURL = ledgerDir.appendingPathComponent(".local/share/tob/ledger/events.jsonl")
        let raw = try String(contentsOf: eventsURL, encoding: .utf8)
            .replacingOccurrences(of: "honest row", with: "tampered row")
        try raw.write(to: eventsURL, atomically: true, encoding: .utf8)
        let output = try await withEnv([
            "TOB_CONFIG_HOME": try xpNoNamesConfigHome(),
            "TOB_SEATS": try flintSeatsConfig(),
            "TOB_LEDGER": ledgerDir.appendingPathComponent(".local/share/tob/ledger").path,
        ]) {
            try await runAgentStatusCapture([])
        }
        XCTAssertTrue(output.contains("unverified"), "tampered ledger must read unverified: \(output)")
        XCTAssertTrue(output.contains("(1 rows)"), "tampered ledger's rows stay counted, not erased: \(output)")
        XCTAssertFalse(output.contains("hash chain verified"), "tampered ledger must not claim verified: \(output)")
    }

    func testAgentStatusJSONDecodesToCharacterPanelJSON() async throws {
        let url = Self.realScorecard
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--json"])
        }
        let data = output.data(using: .utf8) ?? Data()
        let payload = try JSONDecoder().decode(CharacterPanelJSON.self, from: data)
        XCTAssertEqual(payload.characters.count, 1)
        let entry = payload.characters[0]
        XCTAssertEqual(entry.name, "flint")
        XCTAssertEqual(entry.level, 2, "85 xp on the default classic curve is level 2")
        XCTAssertEqual(entry.xp, 85)
        XCTAssertEqual(entry.xpNext, 174)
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
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "TOB_QUESTS": questRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path])
        }
        XCTAssertTrue(output.contains("party: \(quest.id)"), "flint joins the two-worker party: \(output)")

        let glmOutput = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "TOB_QUESTS": questRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "glm53", "--scorecard", url.path])
        }
        XCTAssertTrue(glmOutput.contains("party: none"), "glm53 (seat none) never joins a party: \(glmOutput)")
    }

    // MARK: - locale fallback, read-only store, stale markers

    func testAgentStatusNonUTF8LocaleFallsBackToAscii() async throws {
        let panel = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "C", "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
        }
        XCTAssertTrue(panel.utf8.allSatisfy { $0 < 128 }, "panel under LC_ALL=C must contain no non-ASCII bytes: \(panel)")
        XCTAssertTrue(panel.contains("FLINT Lv"), "the roster line still renders: \(panel)")

        let roster = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "C", "TOB_WORKSPACE": Self.repoRoot.path]) {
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
        _ = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "TOB_CHARACTERS": storeRoot.path, "TOB_WORKSPACE": Self.repoRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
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

        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_CHARACTERS": storeRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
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

        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_CHARACTERS": storeRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", Self.realScorecard.path])
        }
        XCTAssertTrue(output.contains("⚠"), "a computed-older-than-newest-row block must mark the panel stale: \(output)")
        XCTAssertTrue(output.contains("stale"), "the stale line names the drift: \(output)")
    }

    // MARK: - depth: unrounded band boundaries and rounding traps

    func testBandBoundariesOnUnroundedMeans() {
        XCTAssertEqual(CharacterMath.band(forMean: 49.9), 1)
        XCTAssertEqual(CharacterMath.band(forMean: 50.0), 2)
        XCTAssertEqual(CharacterMath.band(forMean: 64.9), 2)
        XCTAssertEqual(CharacterMath.band(forMean: 65.0), 3, "an unrounded mean of exactly 65 is band 3")
        XCTAssertEqual(CharacterMath.band(forMean: 74.9), 3)
        XCTAssertEqual(CharacterMath.band(forMean: 75.0), 4, "exactly 75 is band 4")
        XCTAssertEqual(CharacterMath.band(forMean: 89.9), 4)
        XCTAssertEqual(CharacterMath.band(forMean: 90.0), 5, "exactly 90 is band 5")
        XCTAssertEqual(CharacterMath.band(forMean: nil), 0, "no rows is level 0")
    }

    func testRoundingTrapBandsOnTheUnroundedMeanThroughCompute() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")

        // Ten code rows: nine 75s and one 74 — the unrounded mean is 74.9
        // (display 74.9; integer rounding would give 75, band 4). The band
        // must come from the unrounded 74.9: band 3.
        let trapRows = (0..<10).map { i in
            ScorecardRow(ts: "2026-11-20 20:00", role: "worker", task: "t\(i)",
                         scores: ScorecardScores(code: i == 0 ? 74 : 75))
        }
        let trap = CharacterCompute.state(character: flint, rows: trapRows, source: CharacterSource(scorecardPath: "/tmp/t.jsonl", rowCount: trapRows.count))
        let trapCode = trap.skills.first { $0.name == "code" }
        XCTAssertEqual(trapCode?.mean, 74.9, "the display mean rounds to one decimal")
        XCTAssertEqual(trapCode?.level, 3, "the band comes from the unrounded 74.9, not a rounded 75")

        // (64+65+64+65)/4 = 64.5: band 2 (a rounded-to-int 65 would be 3).
        let lowRows = [64, 65, 64, 65].map { v in
            ScorecardRow(role: "worker", task: "t\(v)", scores: ScorecardScores(code: v))
        }
        let low = CharacterCompute.state(character: flint, rows: lowRows, source: CharacterSource(scorecardPath: "/tmp/t.jsonl", rowCount: lowRows.count))
        XCTAssertEqual(low.skills.first { $0.name == "code" }?.level, 2, "the unrounded 64.5 stays in band 2")
    }

    // MARK: - depth: level curve config

    func testLevelCurveBoundariesDefaultBase() {
        let expectations: [(xp: Int, level: Int, next: Int)] = [
            (0, 0, 100), (99, 0, 100), (100, 1, 400), (399, 1, 400),
            (400, 2, 900), (899, 2, 900), (900, 3, 1600), (10_000, 10, 12_100),
        ]
        for (xp, level, next) in expectations {
            XCTAssertEqual(CharacterMath.level(forXp: xp, base: 100), level, "xp \(xp)")
            XCTAssertEqual(CharacterMath.xpNext(forLevel: level, base: 100), next, "xp \(xp)")
        }
        XCTAssertEqual(CharacterMath.level(forXp: -100, base: 100), 0, "the max(0, ·) clamp keeps a negative total at level 0")
        XCTAssertEqual(CharacterMath.level(forXp: 85, base: 100), 0, "Flint's worked example still holds")
    }

    func testLevelCurveConfiguredBase() throws {
        let config = try CharacterConfig(base: 25)
        XCTAssertEqual(config.curve, "classic", "the curve defaults to the classic big curve (Leif's XP change)")
        XCTAssertEqual(CharacterMath.level(forXp: 25, base: config.base), 1, "xp 25 on a base-25 sqrt curve is level 1")
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 1, base: config.base), 100)
    }

    func testCharacterConfigValidationIsPlainAndNamesTheValue() {
        func expectBadConfig(_ make: () throws -> CharacterConfig, key: String, value: String) {
            do {
                _ = try make()
                XCTFail("\(key) = \(value) must be refused")
            } catch let error as CharacterError {
                guard case .badConfig(let k, let v, _) = error else {
                    return XCTFail("expected badConfig(\(key), \(value)), got \(error)")
                }
                XCTAssertEqual(k, key)
                XCTAssertEqual(v, value)
            } catch {
                XCTFail("expected CharacterError, got \(error)")
            }
        }
        expectBadConfig({ try CharacterConfig(curve: "linear") }, key: "level_curve.curve", value: "linear")
        expectBadConfig({ try CharacterConfig(base: 0) }, key: "level_curve.base", value: "0")
        expectBadConfig({ try CharacterConfig(completionAward: -5) }, key: "xp_awards.completion", value: "-5")
        expectBadConfig({ try CharacterConfig(reviewVerdictAward: -1) }, key: "xp_awards.review_verdict", value: "-1")
        expectBadConfig({ try CharacterConfig(completionMinChough: 101) }, key: "xp_awards.completion_min_chough", value: "101")
    }

    func testAwardConfigDrivesTheEconomyOnFlintRows() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = try CharacterEvidence.loadScorecardRows(from: Self.realScorecard)
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: rows.count)

        let v0 = CharacterCompute.state(character: flint, rows: rows, source: source)
        XCTAssertEqual(v0.xp, 85, "the default config reproduces v0 exactly")

        let raised = try CharacterConfig(reviewVerdictAward: 30)
        let state30 = CharacterCompute.state(character: flint, rows: rows, source: source, config: raised)
        XCTAssertEqual(state30.xp, 130, "40 + 3×30")
        XCTAssertEqual(state30.level, 2, "130 xp is level 2 on the default classic curve (threshold 83)")
        XCTAssertEqual(state30.xpNext, 174)

        let lowered = try CharacterConfig(completionMinChough: 10)
        let stateLow = CharacterCompute.state(character: flint, rows: rows, source: source, config: lowered)
        XCTAssertEqual(stateLow.xp, 125, "the chough-10 row completes too: 2×40 + 3×15")
        XCTAssertEqual(stateLow.tasksCompleted, 2)
    }

    // MARK: - depth: row-level provenance

    func testProvenanceCitesTheExactRowsOnFlintExtract() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = try CharacterEvidence.loadScorecardRows(from: Self.realScorecard)
        let source = CharacterSource(scorecardPath: "docs/evidence/flint-scores.jsonl", rowCount: rows.count)
        let state = CharacterCompute.state(character: flint, rows: rows, source: source)

        let review = state.stats.first { $0.name == "review_accuracy" }
        XCTAssertEqual(review?.value ?? 0, 0.6)
        XCTAssertEqual(review?.provenance, [
            "scorecard:docs/evidence/flint-scores.jsonl:1:2026-11-20 20:30",
            "scorecard:docs/evidence/flint-scores.jsonl:2:2026-11-20 21:10",
            "scorecard:docs/evidence/flint-scores.jsonl:7:2026-11-21 01:25",
        ], "the three reviewer rows, 1-based, with their own ts")

        XCTAssertEqual(state.tasksCompleted, 1)
        XCTAssertEqual(state.tasksCompletedProvenance, [
            "scorecard:docs/evidence/flint-scores.jsonl:8:2026-11-21 10:05",
        ], "the chough-60 completion row")

        for name in ["test_pass_rate", "gate_discipline", "throughput_tok_s"] {
            let stat = state.stats.first { $0.name == name }
            XCTAssertNil(stat?.value, "\(name) is unknown on this extract")
            XCTAssertTrue(stat?.provenance.isEmpty == true, "\(name) unknown means an empty list")
        }
    }

    func testTestPassRateComputedFromEvidenceRows() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let rows = [
            ScorecardRow(ts: "2026-11-21 09:00", role: "worker", task: "a", scores: ScorecardScores(testPassRate: 70)),
            ScorecardRow(ts: "2026-11-21 09:30", role: "worker", task: "b", scores: ScorecardScores(testPassRate: 80)),
        ]
        let state = CharacterCompute.state(character: flint, rows: rows, source: CharacterSource(scorecardPath: "/tmp/t.jsonl", rowCount: rows.count))
        let stat = state.stats.first { $0.name == "test_pass_rate" }
        XCTAssertEqual(stat?.value, 0.75, "the mean of the test_pass_rate rows over 100, two decimals")
        XCTAssertEqual(stat?.provenance, [
            "scorecard:/tmp/t.jsonl:1:2026-11-21 09:00",
            "scorecard:/tmp/t.jsonl:2:2026-11-21 09:30",
        ])
        let testing = state.skills.first { $0.name == "testing" }
        XCTAssertEqual(testing?.level, 2, "the 75 mean is band 4 capped to 2 (n=2)")
        XCTAssertEqual(testing?.capped, true)
        XCTAssertEqual(testing?.capAnnotation, "capped, n=2")
    }

    func testCapAppliesToProcessAndTestingSkills() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        // One row with chough 90: the process pool holds one value (90) — band
        // 5, capped to 2. v0 left process uncapped; the v0 requirement caps
        // every skill with fewer than 3 scored rows.
        let rows = [ScorecardRow(role: "worker", task: "a", scores: ScorecardScores(chough: 90))]
        let state = CharacterCompute.state(character: flint, rows: rows, source: CharacterSource(scorecardPath: "/tmp/t.jsonl", rowCount: rows.count))
        let process = state.skills.first { $0.name == "process" }
        XCTAssertEqual(process?.level, 2)
        XCTAssertEqual(process?.capped, true)
        XCTAssertEqual(process?.capAnnotation, "capped, n=1")
    }

    // MARK: - depth: profile front-matter round-trip

    func testFrontMatterRoundTripIsByteStable() throws {
        let text = """
        ---
        title: Flint
        author_model: flint
        family: Recursive
        tags:
          - character
          - flint
        character_config:
          level_curve:
            curve: sqrt
            base: 25
          xp_awards:
            completion: 40
            review_verdict: 30
            completion_min_chough: 50
        character:
          computed: "2026-11-24T16:20:00Z"
          level: 1
          xp: 685
          xp_next: 900
          skills:
            code: 3
            review: 3
            process: 4
            writing: 2
            testing: 2
          stats:
            review_accuracy: 0.6
            test_pass_rate: null
            gate_discipline: null
            throughput_tok_s: null
            tasks_completed: 17
          provenance:
            review_accuracy: ["scorecard:scores.jsonl:1:2026-11-20 20:30"]
            test_pass_rate: []
            gate_discipline: []
            throughput_tok_s: []
            tasks_completed: ["chough:sessions state=done"]
        ---

        # Flint
        """
        let parsed = try CharacterFrontMatterParser.parse(text)
        XCTAssertEqual(parsed.hasFrontMatter, true)
        XCTAssertEqual(parsed.handWritten.count, 4, "title, author_model, family, tags")
        XCTAssertEqual(parsed.handWritten.first?.key, "title")
        XCTAssertEqual(parsed.config?.base, 25)
        XCTAssertEqual(parsed.config?.reviewVerdictAward, 30)
        XCTAssertEqual(parsed.character?.xp, 685)
        XCTAssertEqual(parsed.character?.xpNext, 900)
        XCTAssertEqual(parsed.character?.skills["code"], 3)
        XCTAssertEqual(parsed.character?.stats["tasks_completed"], 17)
        XCTAssertEqual(parsed.character?.stats["review_accuracy"], 0.6)
        XCTAssertNil(parsed.character?.stats["test_pass_rate"], "null stats parse as nil")
        XCTAssertEqual(parsed.character?.provenance["tasks_completed"], ["chough:sessions state=done"])
        XCTAssertEqual(parsed.character?.provenance["test_pass_rate"], [], "an empty list parses as []")
        XCTAssertTrue(parsed.body.contains("# Flint"), "the body after the closing --- is preserved")

        let once = CharacterFrontMatterParser.emit(parsed)
        let twice = CharacterFrontMatterParser.emit(try CharacterFrontMatterParser.parse(once))
        XCTAssertEqual(once, twice, "emit is byte-stable idempotent")
        let thrice = CharacterFrontMatterParser.emit(try CharacterFrontMatterParser.parse(twice))
        XCTAssertEqual(twice, thrice, "canonical text re-emits byte-identical")
    }

    func testFrontMatterRefusesMalformedBlocks() {
        // Unknown key inside a structured block: plain error, names the key.
        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            character:
              level: 1
              xp: 5
              xp_next: 100
              bogus: 1
            ---
            """, path: "/tmp/p.md")
            XCTFail("an unknown key inside character: must be refused")
        } catch let error as CharacterError {
            guard case .profileParse(let detail) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("bogus"), "the error names the key: \(detail)")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }

        // Duplicate top-level key: plain error.
        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            title: A
            title: B
            ---
            """)
            XCTFail("a duplicate key must be refused")
        } catch let error as CharacterError {
            guard case .profileParse(let detail) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("title"), "the error names the key: \(detail)")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }

        // An invalid curve value: badConfig naming the value.
        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            character_config:
              level_curve:
                curve: linear
            ---
            """)
            XCTFail("curve: linear must be refused")
        } catch let error as CharacterError {
            guard case .badConfig(let key, let value, _) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(key, "level_curve.curve")
            XCTAssertEqual(value, "linear")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }
    }

    func testFrontMatterAbsentParsesAsEmptyAndEmitsTheBody() throws {
        let text = "# No front matter here\n"
        let parsed = try CharacterFrontMatterParser.parse(text)
        XCTAssertEqual(parsed.hasFrontMatter, false)
        XCTAssertNil(parsed.config)
        XCTAssertNil(parsed.character)
        XCTAssertEqual(CharacterFrontMatterParser.emit(parsed), text, "a body-only file emits back unchanged")
    }

    func testV0EraStoredBlockDecodesWithoutTasksCompletedProvenance() throws {
        let json = "{\"computed\": \"2020-01-01T00:00:00Z\", \"level\": 9, \"xp\": 500, \"xpNext\": 3600, \"tasksCompleted\": 7}"
        let block = try JSONDecoder().decode(CharacterStoredBlock.self, from: json.data(using: .utf8) ?? Data())
        XCTAssertEqual(block.level, 9)
        XCTAssertNil(block.tasksCompletedProvenance, "v0-era stored blocks decode leniently")
    }

    // MARK: - depth: golden panel output (design §11.5)

    func testGoldenPanelFlintDefaultGlyphs() async throws {
        let url = Self.realScorecard
        // A fresh, empty quest store pins the party line at `party: none`
        // (the machine quest store is environment-dependent).
        let questRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-golden-quests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: questRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: questRoot) }

        var ledger = ""
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_QUESTS": questRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
            ledger = ProcessInfo.processInfo.environment["TOB_LEDGER"] ?? ""
            return try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path])
        }
        let path = url.path
        let expected = """
        FLINT Lv 2 · 85/174 xp
        ├─ skills   code ████░ 4 · review ██░░░ 2 · process ████░ 4 · writing ██░░░ 2 (capped, n=2) · testing ░░░░░ 0
        ├─ stats    review-accuracy 60% · tests n/a · gate-discipline n/a · throughput n/a
        │          review_accuracy: scorecard:\(path):1:2026-11-20 20:30, scorecard:\(path):2:2026-11-20 21:10, scorecard:\(path):7:2026-11-21 01:25
        │          tasks_completed: scorecard:\(path):8:2026-11-21 10:05
        ├─ xp source  requests: 0 xp · oMLX usage unavailable — requests unknown, 0 paid
        ├─ xp source  tok/s: 0 xp · no own-session terminal — a borrowed rate pays nothing, nil is nil
        ├─ xp source  confidence: 0 xp · no recorded confidence — change awards keep the full value (history never repriced)
        ├─ xp source  tob-use: 0 xp · 0 distinct commands paid · 0 rows today (no daily cap (Leif, 2026-12-11: use is not discouraged)) (ledger: \(ledger)/events.jsonl) — already in the evidence total
        ├─ party    party: none
        └─ log      #55 review fixes (7 findings across 6 files)
        """
        XCTAssertEqual(output, expected + "\n", "the golden sheet (design §11.5)")
    }

    func testGoldenPanelFlintAscii() async throws {
        let url = Self.realScorecard
        let questRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-golden-quests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: questRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: questRoot) }

        var ledger = ""
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_QUESTS": questRoot.path, "TOB_SEATS": try flintSeatsConfig()]) {
            ledger = ProcessInfo.processInfo.environment["TOB_LEDGER"] ?? ""
            return try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--ascii"])
        }
        let path = url.path
        let expected = """
        FLINT Lv 2 - 85/174 xp
        +- skills   code ####. 4 - review ##... 2 - process ####. 4 - writing ##... 2 (capped, n=2) - testing ..... 0
        +- stats    review-accuracy 60% - tests n/a - gate-discipline n/a - throughput n/a
        |          review_accuracy: scorecard:\(path):1:2026-11-20 20:30, scorecard:\(path):2:2026-11-20 21:10, scorecard:\(path):7:2026-11-21 01:25
        |          tasks_completed: scorecard:\(path):8:2026-11-21 10:05
        +- xp source  requests: 0 xp - oMLX usage unavailable - requests unknown, 0 paid
        +- xp source  tok/s: 0 xp - no own-session terminal - a borrowed rate pays nothing, nil is nil
        +- xp source  confidence: 0 xp - no recorded confidence - change awards keep the full value (history never repriced)
        +- xp source  tob-use: 0 xp - 0 distinct commands paid - 0 rows today (no daily cap (Leif, 2026-12-11: use is not discouraged)) (ledger: \(ledger)/events.jsonl) - already in the evidence total
        +- party    party: none
        +- log      #55 review fixes (7 findings across 6 files)
        """
        XCTAssertEqual(output, expected + "\n", "the golden ASCII sheet")
        XCTAssertTrue(output.utf8.allSatisfy { $0 < 128 }, "the ASCII golden stays inside ASCII bytes")
    }

    // MARK: - depth: --profile option, real path

    func testAgentStatusProfileOptionDrivesTheComputation() async throws {
        let url = Self.realScorecard
        let profileDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-profiles-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: profileDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: profileDir) }

        // The level curve comes from the profile; the award sizes are fixed in
        // the binary (REQ-core-38), so a profile's xp_awards cannot change them.
        let raised = profileDir.appendingPathComponent("flint.md")
        try """
        ---
        title: Flint
        character_config:
          level_curve:
            curve: sqrt
            base: 25
          xp_awards:
            completion: 40
            review_verdict: 30
            completion_min_chough: 50
        ---

        # Flint
        """.write(to: raised, atomically: true, encoding: .utf8)

        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--profile", raised.path])
        }
        // Awards are fixed in the binary: the raised review_verdict is ignored and
        // the flint extract still computes its fixed xp of 85 (on the profile's
        // base-25 curve, that is level 1).
        XCTAssertTrue(output.contains("FLINT Lv 1 · 85/100 xp"), "the level curve comes from the profile while the award sizes stay fixed: \(output)")

        // A profile without character_config: keeps the v0 defaults.
        let bare = profileDir.appendingPathComponent("bare.md")
        try """
        ---
        title: Flint
        ---

        # Flint
        """.write(to: bare, atomically: true, encoding: .utf8)
        let defaultOutput = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "LC_ALL": "en_US.UTF-8", "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--profile", bare.path])
        }
        XCTAssertTrue(defaultOutput.contains("FLINT Lv 2 · 85/174 xp"), "no character_config keeps the default classic curve: \(defaultOutput)")

        do {
            _ = try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--profile", "/nope/missing-profile.md"])
            return XCTFail("a missing profile must exit non-zero")
        } catch {
            XCTAssertEqual((error as? ExitCode)?.rawValue, 1)
        }

        let bad = profileDir.appendingPathComponent("bad.md")
        try """
        ---
        character_config:
          level_curve:
            curve: linear
        ---
        """.write(to: bad, atomically: true, encoding: .utf8)
        do {
            _ = try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--profile", bad.path])
            return XCTFail("an invalid config must exit non-zero")
        } catch {
            XCTAssertEqual((error as? ExitCode)?.rawValue, 1)
        }
    }

    func testProfileErrorMessagesNameTheProblem() {
        let missing = CharacterError.missingProfile("/tmp/flint.md")
        XCTAssertTrue(missing.description.contains("/tmp/flint.md"), "the missing-profile error names the path: \(missing)")
        let config = CharacterError.badConfig(key: "level_curve.curve", value: "linear", hint: "1.0 accepts only \"sqrt\"")
        XCTAssertTrue(config.description.contains("linear"), "the bad-config error names the value: \(config)")
        XCTAssertTrue(config.description.contains("level_curve.curve"), "the bad-config error names the key: \(config)")
    }

    func testAgentStatusJSONCarriesTasksCompletedAndRowCitations() async throws {
        let url = Self.realScorecard
        let output = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome(), "TOB_SEATS": try flintSeatsConfig()]) {
            try await runAgentStatusCapture(["--panel", "flint", "--scorecard", url.path, "--json"])
        }
        let payload = try JSONDecoder().decode(CharacterPanelJSON.self, from: output.data(using: .utf8) ?? Data())
        let entry = payload.characters[0]
        XCTAssertEqual(entry.tasksCompleted, 1)
        XCTAssertEqual(entry.tasksCompletedProvenance, ["scorecard:\(url.path):8:2026-11-21 10:05"])
        let review = entry.stats.first { $0.name == "review_accuracy" }
        XCTAssertEqual(review?.provenance.count, 3, "row-level citations ride in the JSON")
        XCTAssertEqual(entry.stats.first { $0.name == "test_pass_rate" }?.provenance, [], "unknown stays an empty list")
    }

    // MARK: - depth fix round 2: review findings

    func testQuotedScalarEscapesRoundTripByteStable() throws {
        // M1: a value containing a double-quote AND a backslash. Hand-written
        // keys are preserved verbatim (stable by construction); the strict
        // `character:` block escapes on emit and must unescape on parse, so
        // every parse→emit cycle is byte-stable (the glm53 growth probe).
        let text = """
        ---
        title: a"b and c\\d
        character:
          computed: "a\"b and c\\\\d"
          level: 1
          xp: 100
          xp_next: 400
          skills:
            code: 3
          stats:
            review_accuracy: 0.6
          provenance:
            review_accuracy: []
        ---

        # Flint
        """
        let parsed = try CharacterFrontMatterParser.parse(text)
        let title = parsed.handWritten.first { $0.key == "title" }
        XCTAssertEqual(title?.value, "a\"b and c\\d", "a bare hand-written value stays literal")
        XCTAssertEqual(parsed.character?.computed, "a\"b and c\\d", "the quoted computed value unescapes to the bare value")

        let once = CharacterFrontMatterParser.emit(parsed)
        let expectedLine = "computed: \"a\\\"b and c\\\\d\""
        XCTAssertTrue(once.contains(expectedLine), "emit re-escapes the strict scalar: \(once)")
        let twice = CharacterFrontMatterParser.emit(try CharacterFrontMatterParser.parse(once))
        XCTAssertEqual(once, twice, "the round-trip is byte-stable for values with escapes")
        let thrice = CharacterFrontMatterParser.emit(try CharacterFrontMatterParser.parse(twice))
        XCTAssertEqual(twice, thrice, "no growth on any further cycle (the M1 probe)")

        // A dangling escape inside a quoted strict scalar is a plain error naming the field.
        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            character:
              computed: "a\\"
              level: 1
              xp: 10
              xp_next: 100
            ---
            """)
            XCTFail("a dangling escape must be refused")
        } catch let error as CharacterError {
            guard case .profileParse(let detail) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("character.computed") && detail.contains("dangling"), "the error names the field: \(detail)")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }
    }

    func testLevelMathIsTotalOnOutOfContractInputs() {
        // LOW 3: the public math must not trap on inputs the config would refuse.
        XCTAssertEqual(CharacterMath.level(forXp: 100, base: 0), 0, "base 0 is total, not a trap")
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 0, base: 0), 0, "xpNext with base 0 is total, not a trap")
        XCTAssertEqual(CharacterMath.xpNext(forLevel: Int.max, base: 100), Int.max, "a threshold above Int.max clamps instead of trapping")
        XCTAssertEqual(CharacterMath.level(forXp: 1_000_000_000, base: 1), 31622, "a large-but-exact xp still computes (floor of sqrt(1e9))")
    }

    func testCharacterConfigDecodingRoutesThroughValidation() throws {
        func expectBadJSON(_ json: String, key: String, value: String) {
            do {
                let config = try JSONDecoder().decode(CharacterConfig.self, from: json.data(using: .utf8) ?? Data())
                return XCTFail("\(json) must be refused, got \(config)")
            } catch let error as CharacterError {
                guard case .badConfig(let k, let v, _) = error else { return XCTFail("expected badConfig, got \(error)") }
                XCTAssertEqual(k, key)
                XCTAssertEqual(v, value)
            } catch {
                XCTFail("expected CharacterError, got \(error)")
            }
        }
        expectBadJSON("{\"base\": 0}", key: "level_curve.base", value: "0")
        expectBadJSON("{\"curve\": \"linear\"}", key: "level_curve.curve", value: "linear")
        expectBadJSON("{\"reviewVerdictAward\": -1}", key: "xp_awards.review_verdict", value: "-1")
        expectBadJSON("{\"completionMinChough\": 101}", key: "xp_awards.completion_min_chough", value: "101")

        // A valid partial JSON decodes with the v1 defaults for the missing keys.
        let config = try JSONDecoder().decode(CharacterConfig.self, from: "{\"base\": 25}".data(using: .utf8) ?? Data())
        XCTAssertEqual(config.base, 25)
        XCTAssertEqual(config.curve, "classic")
        XCTAssertEqual(config.completionAward, 40)
        XCTAssertEqual(config.reviewVerdictAward, 15)
        XCTAssertEqual(config.completionMinChough, 50)
    }

    func testCitationTimestampsWithColonsRoundTrip() throws {
        // LOW 4: citations embed raw ts (and paths) that contain colons. The
        // grammar stays display-only, but in the front matter every citation
        // is a quoted string, so colons must survive the round-trip intact.
        let citation = "scorecard:/tmp/a:b.jsonl:1:2026-11-20 20:30"
        let text = """
        ---
        character:
          computed: "2026-11-24T16:20:00Z"
          level: 1
          xp: 100
          xp_next: 400
          skills:
            code: 3
          stats:
            review_accuracy: 0.6
          provenance:
            review_accuracy: ["\(citation)"]
        ---

        body
        """
        let parsed = try CharacterFrontMatterParser.parse(text)
        XCTAssertEqual(parsed.character?.provenance["review_accuracy"], [citation], "the colon-bearing citation survives parse intact")
        let once = CharacterFrontMatterParser.emit(parsed)
        let twice = CharacterFrontMatterParser.emit(try CharacterFrontMatterParser.parse(once))
        XCTAssertEqual(once, twice, "stable across cycles")
    }

    func testParseBlockRejectsDuplicateAndUnknownSubKeys() {
        // LOW 6: the sub-sections are strict — duplicates and unknown keys
        // are plain errors, not silent overwrites or drops.
        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            character:
              level: 1
              xp: 10
              xp_next: 100
              skills:
                code: 3
                code: 4
            ---
            """)
            XCTFail("a duplicate skills key must be refused")
        } catch let error as CharacterError {
            guard case .profileParse(let detail) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("code") && detail.contains("duplicate"), "the error names the key: \(detail)")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }

        do {
            _ = try CharacterFrontMatterParser.parse("""
            ---
            character:
              level: 1
              xp: 10
              xp_next: 100
              stats:
                bogus: 1
            ---
            """)
            XCTFail("an unknown stats key must be refused")
        } catch let error as CharacterError {
            guard case .profileParse(let detail) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("bogus") && detail.contains("character.stats"), "the error names the key and section: \(detail)")
        } catch {
            XCTFail("expected CharacterError, got \(error)")
        }
    }

    // MARK: - helpers

    /// Write a flint + glm53 seat roster to a temp `tob.toml` and return its
    /// path, so handler-level tests pin the user roster they render (agent-safety-1
    /// scope 2: the one seats file is `~/.config/tob/tob.toml`, overridable with
    /// `TOB_SEATS`).
    /// The caller owns the temp directory's lifetime (withEnv restores env in its
    /// defer, which runs only after the returned path has been consumed).

    /// A config home whose xp.toml declares an explicit empty `[names]`
    /// table: the shipped map (flint → bonsai) is replaced, so a test passing
    /// the flint extract keeps attributing it to the flint panel. (The
    /// alias path itself is pinned in XpSourcesTests.)
    private func xpNoNamesConfigHome() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-xp-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try "[names]\n".write(to: dir.appendingPathComponent("xp.toml", isDirectory: false), atomically: true, encoding: .utf8)
        return dir.path
    }

    private func flintSeatsConfig() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-characters-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"

        [seats.glm53]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    /// Run `body` with each env var set to its value (or unset when nil), then
    /// put the environment back EXACTLY as it was: a variable that had a value
    /// comes back with that value, and one that was UNSET before the call is
    /// `unsetenv`'d again, never left holding this test's value.
    ///
    /// The pre-q14 version kept the prior values in a `[String: String?]`
    /// dictionary, whose subscript DROPS a nil: a previously-unset variable was
    /// never remembered, so it was never removed afterwards and leaked into
    /// every later test in the process (the q13 change reported this; the suite
    /// only passed because tests overwrite the same keys in a lucky order).
    private func withEnv(_ vars: [String: String?], _ body: () async throws -> String) async throws -> String {
        // Isolate the evidence ledger by default: these tests pin exact award
        // math from scorecard fixtures, so unless a test overrides TOB_LEDGER
        // it points at a fresh empty directory (the real user ledger must not
        // leak into assertions).
        var effective = vars
        if effective["TOB_LEDGER"] == nil {
            effective["TOB_LEDGER"] = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("tob-ledger-test-\(UUID().uuidString)", isDirectory: true).path
        }
        // Keep live probes off the real oMLX: the party-DPS probe (oMLX usage +
        // hc samples) against a busy one-request-at-a-time server wedged CI for
        // 15 minutes twice (PR #105/#106, 2026-12-09). Unless a test overrides
        // TOB_OMLX_URL it points at a closed port, so the probe fails fast and
        // the panel renders without the DPS section.
        if effective["TOB_OMLX_URL"] == nil {
            effective["TOB_OMLX_URL"] = "http://127.0.0.1:9"
        }
        let vars = effective
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for (name, value) in vars {
            if let prior = getenv(name).map({ String(cString: $0) }) {
                previouslySet[name] = prior
            } else {
                previouslyUnset.append(name)
            }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in previouslySet { setenv(name, value, 1) }
            for name in previouslyUnset { unsetenv(name) }
        }
        return try await body()
    }

    // MARK: - test hygiene: withEnv restores the exact prior environment

    /// q14, the test-infrastructure bug the q13 change reported instead of
    /// fixing: `withEnv` restored only the variables that already had a value, so
    /// a key that was UNSET before the call stayed set afterwards and leaked into
    /// every later test in the xctest process. This pin fails against that
    /// helper — the key still holds the test's value when `withEnv` returns.
    func testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall() async throws {
        let name = "TOB_Q14_ENV_LEAK_PIN"
        XCTAssertNil(getenv(name), "the pin needs a key the test process does not carry")
        var seenInside: String?
        _ = try await withEnv([name: "/tmp/tob-q14-leak"]) {
            seenInside = getenv(name).map { String(cString: $0) }
            return ""
        }
        XCTAssertEqual(seenInside, "/tmp/tob-q14-leak", "the body sees the value withEnv set")
        XCTAssertNil(
            getenv(name),
            "a key that was unset before withEnv must be unset after it, or it leaks into every later test in the process")
    }

    /// The exact mechanism behind `testAgentStatusNonUTF8LocaleFallsBackToAscii`
    /// passing by accident: one section's TOB_SEATS reaching the next section that
    /// never sets it, so a "genuinely empty roster" section was never empty.
    func testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt() async throws {
        let priorSeats = getenv("TOB_SEATS").map { String(cString: $0) }
        _ = try await withEnv(["TOB_SEATS": try flintSeatsConfig()]) {
            // The panel section: it sets TOB_SEATS and nothing restores it.
            return "panel"
        }
        var secondSectionSawSeats: String?
        _ = try await withEnv(["TOB_CONFIG_HOME": try xpNoNamesConfigHome()]) {
            secondSectionSawSeats = getenv("TOB_SEATS").map { String(cString: $0) }
            return "roster"
        }
        XCTAssertEqual(
            secondSectionSawSeats, priorSeats,
            "a section that never sets TOB_SEATS sees the process's prior value, not the previous section's")
    }

    /// The guard half of the restore contract (green before and after the fix):
    /// restoring is exact, so a key that held a value comes back with exactly
    /// that value — including when the body overwrote it or cleared it for the
    /// duration of the call.
    func testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared() async throws {
        let name = "TOB_Q14_ENV_RESTORE_PIN"
        setenv(name, "prior-value", 1)
        defer { unsetenv(name) }
        _ = try await withEnv([name: "test-value"]) { "set" }
        XCTAssertEqual(
            getenv(name).map { String(cString: $0) }, "prior-value",
            "a key that had a value comes back with exactly that value")
        _ = try await withEnv([name: nil]) { "cleared" }
        XCTAssertEqual(
            getenv(name).map { String(cString: $0) }, "prior-value",
            "clearing a key inside the body does not delete the value the process had before the call")
    }

    private func decodeLine(_ line: String) throws -> ScorecardRow {
        guard let data = line.data(using: .utf8) else { throw NSError(domain: "test", code: 1) }
        return try JSONDecoder().decode(ScorecardRow.self, from: data)
    }

    private func runAgentStatusCapture(_ arguments: [String]) async throws -> String {
        // The driving surface is name-first (`tob agent <name> status`): the
        // seat rides the parent positional and the status subcommand follows
        // it, so these captures normalize onto `[<seat>, status, …options]`.
        var agentArguments = arguments
        if let panelIndex = agentArguments.firstIndex(where: { $0.hasPrefix("--panel") }),
           agentArguments.index(after: panelIndex) < agentArguments.count {
            let panel = agentArguments[agentArguments.index(after: panelIndex)]
            agentArguments = [panel, "status"] + agentArguments.filter { $0 != "--panel" && $0 != panel }
        } else if let first = agentArguments.first, !first.hasPrefix("-") {
            agentArguments = [first, "status"] + Array(agentArguments[1...])
        }
        let command = try Agent.parseAsRoot(agentArguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    /// Run `body` with stdout redirected into a pipe and return what it printed.
    /// The pipe is drained on another thread while `body` runs. Reading only
    /// after `body` returns deadlocks when the panel is larger than the pipe
    /// buffer: `print` blocks, `body` never returns, and the read never starts.
    /// That is the CI hang in `testAgentStatusPanelMarkerReflectsLedgerVerifyResult`.
    private func captureStdout(_ body: () async throws -> Void) async throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        flushStandardOut()
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        close(fds[1])
        let readFD = fds[0]
        let captured = CapturedPipe()
        let finished = DispatchSemaphore(value: 0)
        Thread.detachNewThread {
            captured.bytes = (try? FileHandle(fileDescriptor: readFD, closeOnDealloc: false).readDataToEndOfFile()) ?? Data()
            finished.signal()
        }
        func restore() -> String {
            flushStandardOut()
            // Restoring stdout closes the pipe's last write end, so the reader
            // reaches EOF. Close the read end only after that read returns.
            // Closing it first raises NSFileHandleOperationException and aborts
            // xctest (the read is an Objective-C exception, not a Swift error).
            _ = dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            finished.wait()
            close(readFD)
            return String(data: captured.bytes, encoding: .utf8) ?? ""
        }
        do {
            try await body()
            return restore()
        } catch {
            _ = restore()
            throw error
        }
    }
}

/// Bytes read from the capture pipe. The reader thread writes them once, then
/// the test reads them after `finished` is signaled.
private final class CapturedPipe: @unchecked Sendable {
    var bytes = Data()
}
