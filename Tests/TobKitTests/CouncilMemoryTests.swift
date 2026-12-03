import XCTest
@testable import TobKit

/// REQ-core-45: the per-advisor council memory — the convening prompt loads
/// prior verdicts, settled verdicts append, the cap rolls up honestly, and a
/// first round has no memory.
final class CouncilMemoryTests: XCTestCase {
    private func tempRoot() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("council-memory-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func testFirstRoundHasNoMemory() throws {
        let memory = CouncilFanout.CouncilMemory(root: try tempRoot())
        XCTAssertNil(memory.load(for: "astra"))
    }

    func testAppendThenLoadRoundTripsTheVerdict() throws {
        let root = try tempRoot()
        let memory = CouncilFanout.CouncilMemory(root: root)
        try memory.append(seat: "astra", verdict: "Verdict: pass — F1 verified live")
        let loaded = try XCTUnwrap(memory.load(for: "astra"))
        XCTAssertTrue(loaded.contains("Verdict: pass — F1 verified live"))
        XCTAssertTrue(loaded.contains("## round "))
    }

    func testCapRollsUpOldRoundsWithAnHonestLine() throws {
        let root = try tempRoot()
        let memory = CouncilFanout.CouncilMemory(root: root)
        for i in 1...14 {
            try memory.append(seat: "fable", verdict: "round \(i) verdict", date: Date(timeIntervalSince1970: TimeInterval(i) * 60))
        }
        let loaded = try XCTUnwrap(memory.load(for: "fable"))
        XCTAssertTrue(loaded.contains("earlier rounds not shown"), "the rollup line must be present")
        XCTAssertTrue(loaded.contains("round 14 verdict"), "the newest round stays")
        XCTAssertFalse(loaded.contains("round 1 verdict"), "the oldest rolled-up round is summarized, not dropped silently")
        XCTAssertEqual(loaded.components(separatedBy: "\n## round ").count - 1, 10, "the cap keeps 10 entries")
    }

    func testMemoryFilesArePerSeat() throws {
        let root = try tempRoot()
        let memory = CouncilFanout.CouncilMemory(root: root)
        try memory.append(seat: "astra", verdict: "astra's verdict")
        try memory.append(seat: "fable", verdict: "fable's verdict")
        XCTAssertTrue(try XCTUnwrap(memory.load(for: "astra")).contains("astra's verdict"))
        XCTAssertFalse(try XCTUnwrap(memory.load(for: "astra")).contains("fable's verdict"))
        XCTAssertTrue(try XCTUnwrap(memory.load(for: "fable")).contains("fable's verdict"))
    }
}
