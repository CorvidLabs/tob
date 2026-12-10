import Foundation
import XCTest
@testable import TobKit
@testable import tob

/// The default scorecard and the roster provenance line (q-5 finding 4, q-3
/// finding 4). Two defects are pinned here:
///
/// 1. the provenance line printed the FIRST roster character's source, so with
///    one hard-coded scorecard it rendered `computed from  (0 rows)` — a blank
///    path and a zero count — beside a real ledger's row count;
/// 2. ledger rows whose actor is not on the roster were dropped silently by the
///    XP computation, so an empty XP column looked broken instead of empty.
///
/// The per-seat default (`<tob workspace>/docs/evidence/<seat>-scores.jsonl`)
/// keeps the old single-file default readable: `qwen4-scores.jsonl` is still one
/// of the per-seat paths.
final class AgentDefaultScorecardTests: XCTestCase {
    private func repoRoot() -> URL {
        // Tests run from the package root two levels above Tests/.
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // Tests/TobKitTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // repo root
    }

    // MARK: - per-seat default

    func testDefaultScorecardPathsAreOnePerSeat() {
        let paths = AgentStatus.defaultScorecardRelativePaths(seatIds: ["glm53", "qwen4", "bonsai"])
        XCTAssertEqual(paths, [
            "docs/evidence/glm53-scores.jsonl",
            "docs/evidence/qwen4-scores.jsonl",
            "docs/evidence/bonsai-scores.jsonl",
        ])
    }

    func testDefaultScorecardDirectoryIsTheCommittedEvidenceDirectory() {
        XCTAssertEqual(AgentStatus.defaultScorecardDirectoryRelativePath, "docs/evidence")
        let directory = repoRoot().appendingPathComponent(AgentStatus.defaultScorecardDirectoryRelativePath, isDirectory: true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.path), "the default scorecard directory must be committed, not advertised")
    }

    /// Backwards compatibility: the single hard-coded default that shipped before
    /// q-5 is still one of the per-seat defaults, so an existing
    /// `qwen4-scores.jsonl` keeps being read.
    func testTheOldSingleDefaultIsStillAPerSeatDefault() throws {
        let legacyRelative = "docs/evidence/qwen4-scores.jsonl"
        let path = repoRoot().appendingPathComponent(legacyRelative)
        XCTAssertTrue(FileManager.default.fileExists(atPath: path.path), "the legacy default scorecard file must stay committed")
        let id = AgentStatus.characterId(forScorecardPath: path.path)
        XCTAssertEqual(id, "qwen4", "the legacy filename stem names a real seat")
        let seatedIds = ["bonsai", "bonsai-review", "glm53", "grok", "qwen4", "rune-smoke", "weekly-facts"]
        XCTAssertTrue(seatedIds.contains(id), "the default scorecard's character id must be a seated id")
        XCTAssertTrue(
            AgentStatus.defaultScorecardRelativePaths(seatIds: seatedIds).contains(legacyRelative),
            "the per-seat defaults must include the legacy path"
        )
    }

    // MARK: - provenance line

    private func event(_ seq: Int, _ actor: String, kind: String = "completion", witnessed: Bool = true) -> EvidenceLedgerEvent {
        EvidenceLedgerEvent(
            seq: seq,
            ts: "2026-12-10T00:00:0\(seq)Z",
            actor: actor,
            kind: kind,
            workItem: "work-\(seq)",
            claim: "claim",
            evidence: "evidence",
            witness: "tob/test",
            prevHash: "hash",
            witnessed: witnessed
        )
    }

    func testProvenanceLineNamesACharacterThatHasASource() {
        let line = AgentStatus.provenanceLine(
            scorecards: [(characterId: "glm53", path: "/ws/docs/evidence/glm53-scores.jsonl", rowCount: 42)],
            ledgerPath: "/ledger/events.jsonl",
            ledgerRowCount: 1,
            ledgerVerified: true,
            ledgerEvents: [event(1, "glm53")],
            rosterIds: ["glm53", "qwen4"],
            scorecardSearch: "/ws/docs/evidence/<seat>-scores.jsonl"
        )
        XCTAssertTrue(line.hasPrefix("scorecard: glm53 /ws/docs/evidence/glm53-scores.jsonl (42 rows) · "), line)
        XCTAssertTrue(line.contains("ledger: /ledger/events.jsonl (1 rows)"), line)
    }

    /// The defect itself: with no seat holding a scorecard the line must say so
    /// and name where it looked. It must never render a blank path, and it must
    /// never claim a row count of 0 for a source it never read.
    func testProvenanceLineSaysNoneWhenNoSeatHasAScorecard() {
        let line = AgentStatus.provenanceLine(
            scorecards: [],
            ledgerPath: "/ledger/events.jsonl",
            ledgerRowCount: 36,
            ledgerVerified: true,
            ledgerEvents: [event(1, "glm53")],
            rosterIds: ["bonsai", "glm53"],
            scorecardSearch: "/ws/docs/evidence/<seat>-scores.jsonl"
        )
        XCTAssertTrue(line.hasPrefix("scorecard: none (no seated character has /ws/docs/evidence/<seat>-scores.jsonl)"), line)
        XCTAssertFalse(line.contains("computed from"), "the old blank-source wording is gone: \(line)")
        XCTAssertFalse(line.contains("  "), "no blank path may survive into the line: \(line)")
    }

    /// The two sources stay separate clauses: the scorecard clause never carries
    /// the ledger's path or count, which is what made "0 rows beside a 36-row
    /// ledger" read as a contradiction.
    func testProvenanceLineKeepsTheTwoSourcesSeparate() {
        let line = AgentStatus.provenanceLine(
            scorecards: [(characterId: "qwen4", path: "/ws/qwen4-scores.jsonl", rowCount: 0)],
            ledgerPath: "/ledger/events.jsonl",
            ledgerRowCount: 36,
            ledgerVerified: true,
            ledgerEvents: [event(1, "qwen4")],
            rosterIds: ["qwen4"],
            scorecardSearch: "/ws/<seat>-scores.jsonl"
        )
        let scorecardClause = line.components(separatedBy: " · ")[0]
        let ledgerClause = line.components(separatedBy: " · ")[1]
        XCTAssertEqual(scorecardClause, "scorecard: qwen4 /ws/qwen4-scores.jsonl (0 rows)")
        XCTAssertTrue(ledgerClause.hasPrefix("ledger: /ledger/events.jsonl (36 rows)"), ledgerClause)
        XCTAssertFalse(scorecardClause.contains("ledger"), scorecardClause)
        XCTAssertFalse(ledgerClause.contains("scorecard"), ledgerClause)
    }

    /// Off-roster ledger rows are counted and named, busiest actor first, instead
    /// of being dropped silently by the XP computation.
    func testProvenanceLineCountsOffRosterLedgerRows() {
        let events = [
            event(1, "none"),
            event(2, "none"),
            event(3, "flint"),
            event(4, "glm53"),
        ]
        let line = AgentStatus.provenanceLine(
            scorecards: [],
            ledgerPath: "/ledger/events.jsonl",
            ledgerRowCount: events.count,
            ledgerVerified: true,
            ledgerEvents: events,
            rosterIds: ["glm53", "qwen4"],
            scorecardSearch: "/ws/<seat>-scores.jsonl"
        )
        XCTAssertTrue(line.contains("3 of 4 rows name an actor off the roster (none 2, flint 1)"), line)
    }

    /// Every ledger row names a roster actor: no off-roster clause at all.
    func testProvenanceLineOmitsTheOffRosterClauseWhenEveryRowIsOnTheRoster() {
        let line = AgentStatus.provenanceLine(
            scorecards: [],
            ledgerPath: "/ledger/events.jsonl",
            ledgerRowCount: 2,
            ledgerVerified: false,
            ledgerEvents: [event(1, "glm53"), event(2, "qwen4", kind: "review_verdict", witnessed: false)],
            rosterIds: ["glm53", "qwen4"],
            scorecardSearch: "/ws/<seat>-scores.jsonl"
        )
        XCTAssertFalse(line.contains("off the roster"), line)
        XCTAssertTrue(line.contains(" · unverified · "), "an unverified chain says so: \(line)")
    }

    /// Several seats holding their own scorecards: the line names the first and
    /// says how many more there are, so one seat's file is not read as the whole
    /// provenance.
    func testProvenanceLineSaysHowManyMoreSeatsHaveAScorecard() {
        let line = AgentStatus.provenanceLine(
            scorecards: [
                (characterId: "glm53", path: "/ws/glm53-scores.jsonl", rowCount: 7),
                (characterId: "qwen4", path: "/ws/qwen4-scores.jsonl", rowCount: 0),
            ],
            ledgerPath: nil,
            ledgerRowCount: nil,
            ledgerVerified: nil,
            ledgerEvents: [],
            rosterIds: ["glm53", "qwen4"],
            scorecardSearch: "/ws/<seat>-scores.jsonl"
        )
        XCTAssertEqual(line, "scorecard: glm53 /ws/glm53-scores.jsonl (7 rows) (+1 more seat scored)")
    }
}
