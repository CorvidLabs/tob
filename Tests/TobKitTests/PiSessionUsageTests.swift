import XCTest
@testable import TobKit

final class PiSessionUsageTests: XCTestCase {

    // MARK: - the cwd slug rule (pinned against pi's real session dirs)

    func testSlugMatchesPiSessionDirectoryNames() {
        // The real directories observed under ~/.pi/agent/sessions:
        XCTAssertEqual(PiSessionUsageSampler.slug(forCwdPath: "/Users/example/Development/CorvidLabs"), "--Users-example-Development-CorvidLabs--")
        XCTAssertEqual(PiSessionUsageSampler.slug(forCwdPath: "/private/tmp"), "--private-tmp--")
        XCTAssertEqual(PiSessionUsageSampler.slug(forCwdPath: "/private/tmp/bench"), "--private-tmp-bench--")
        // The sampler standardizes /tmp → /private/tmp before slugging; the raw
        // slug of the unresolved path keeps its own shape.
        XCTAssertEqual(PiSessionUsageSampler.slug(forCwdPath: "/tmp/bench"), "--tmp-bench--")
    }

    // MARK: - sampling one session's own record

    private func writeSession(_ dir: URL, name: String, lines: [String]) throws -> URL {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent(name)
        try lines.joined(separator: "\n").data(using: .utf8)!.write(to: file)
        return file
    }

    private func assistant(timestamp: Double, durationMs: Int, output: Int, reasoning: Int) -> String {
        let message: [String: Any] = [
            "role": "assistant",
            "timestamp": timestamp,
            "durationMs": durationMs,
            "usage": ["output": output, "reasoning": reasoning, "input": 100],
        ]
        let entry: [String: Any] = ["type": "message", "message": message]
        return String(data: try! JSONSerialization.data(withJSONObject: entry), encoding: .utf8)!
    }

    private func toolResult(timestamp: Double, isError: Bool, text: String) -> String {
        let message: [String: Any] = [
            "role": "toolResult",
            "timestamp": timestamp,
            "isError": isError,
            "content": [["type": "text", "text": text]],
        ]
        let entry: [String: Any] = ["type": "message", "message": message]
        return String(data: try! JSONSerialization.data(withJSONObject: entry), encoding: .utf8)!
    }

    func testSampleComputesPerSessionRateFromSessionOwnedCounters() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pi-usage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let dir = root.appendingPathComponent("--private-tmp-bench--")
        let since = Date(timeIntervalSince1970: 1000)
        let file = try writeSession(dir, name: "2026-12-06T00-00-00Z_x.jsonl", lines: [
            assistant(timestamp: 1_000_500, durationMs: 1000, output: 40, reasoning: 10),
            assistant(timestamp: 1_001_000, durationMs: 2000, output: 80, reasoning: 20),
            // A tool error the session recorded (a malformed call surfaces here).
            toolResult(timestamp: 1_001_100, isError: true, text: "Malformed tool call: missing name\nmore"),
            toolResult(timestamp: 1_001_200, isError: false, text: "ok"),
        ])
        let usage = try PiSessionUsageSampler.sample(sessionFile: file, since: since)
        XCTAssertEqual(usage.assistantMessages, 2)
        XCTAssertEqual(usage.generatedTokens, 150)
        XCTAssertEqual(usage.generationMs, 3000)
        // 150 tokens over 3 s of the session's own generation time.
        XCTAssertEqual(usage.generationTps ?? 0, 50, accuracy: 0.001)
        XCTAssertEqual(usage.toolErrors, ["Malformed tool call: missing name"])
    }

    func testSampleHonoursTheSinceBound() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pi-usage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let dir = root.appendingPathComponent("--private-tmp-bench--")
        let file = try writeSession(dir, name: "y.jsonl", lines: [
            assistant(timestamp: 500_000, durationMs: 60_000, output: 999, reasoning: 0),
            assistant(timestamp: 1_500_000, durationMs: 1000, output: 30, reasoning: 0),
        ])
        let usage = try PiSessionUsageSampler.sample(sessionFile: file, since: Date(timeIntervalSince1970: 1000))
        XCTAssertEqual(usage.assistantMessages, 1)
        XCTAssertEqual(usage.generatedTokens, 30)
        XCTAssertEqual(usage.generationMs, 1000)
    }

    func testMissingRateStaysMissing() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pi-usage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let dir = root.appendingPathComponent("--private-tmp-bench--")
        // A session whose messages carry no durationMs: no rate, honestly.
        let file = try writeSession(dir, name: "z.jsonl", lines: [
            assistant(timestamp: 1_000_500, durationMs: 0, output: 40, reasoning: 0),
        ])
        let usage = try PiSessionUsageSampler.sample(sessionFile: file, since: Date(timeIntervalSince1970: 1000))
        XCTAssertNil(usage.generationTps)
        XCTAssertEqual(usage.generatedTokens, 40)
    }

    func testNewestSessionFilePicksTheRunSession() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pi-usage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let dir = root.appendingPathComponent("--private-tmp-bench--")
        let old = try writeSession(dir, name: "a-old.jsonl", lines: ["{}"])
        let new = try writeSession(dir, name: "b-new.jsonl", lines: ["{}"])
        // The old record's last write sits before the run's start; the new one inside it.
        let now = Date()
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-300)], ofItemAtPath: old.path)
        try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: new.path)
        let picked = PiSessionUsageSampler.newestSessionFile(
            cwd: URL(fileURLWithPath: "/private/tmp/bench"),
            after: now.addingTimeInterval(-60),
            sessionsRoot: root
        )
        XCTAssertEqual(picked?.lastPathComponent, new.lastPathComponent)
    }

    func testNewestSessionFileReturnsNilWhenNothingIsNewEnough() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pi-usage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let dir = root.appendingPathComponent("--private-tmp-bench--")
        let old = try writeSession(dir, name: "a-old.jsonl", lines: ["{}"])
        let now = Date()
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-300)], ofItemAtPath: old.path)
        let picked = PiSessionUsageSampler.newestSessionFile(
            cwd: URL(fileURLWithPath: "/private/tmp/bench"),
            after: now.addingTimeInterval(-60),
            sessionsRoot: root
        )
        XCTAssertNil(picked)
    }

    func testSampleRefusesAMissingRecord() {
        XCTAssertThrowsError(
            try PiSessionUsageSampler.sample(
                sessionFile: URL(fileURLWithPath: "/nonexistent/pi-session.jsonl"),
                since: Date()
            )
        )
    }
}
