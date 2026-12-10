import XCTest
@testable import tob

/// The default scorecard (Grok round-3 minor 3 fix, corvid-agent review):
/// the default path must exist in the repo and its filename stem must name a
/// real character id — a default that resolves to nothing is the same
/// "names something that isn't there" defect the sweep fixes elsewhere.
final class AgentDefaultScorecardTests: XCTestCase {
    private func repoRoot() -> URL {
        // Tests run from the package root two levels above Tests/.
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // Tests/TobKitTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // repo root
    }

    func testDefaultScorecardExistsAndMapsToASeatedId() throws {
        let path = repoRoot().appendingPathComponent("docs/evidence/qwen4-scores.jsonl")
        XCTAssertTrue(FileManager.default.fileExists(atPath: path.path), "the default scorecard file must be committed, not advertised")
        let id = AgentStatus.characterId(forScorecardPath: path.path)
        XCTAssertEqual(id, "qwen4", "the default filename stem names a real seat")
        let seatedIds = ["bonsai", "bonsai-review", "glm53", "grok", "qwen4", "rune-smoke", "weekly-facts"]
        XCTAssertTrue(seatedIds.contains(id), "the default scorecard's character id must be a seated id")
    }
}
