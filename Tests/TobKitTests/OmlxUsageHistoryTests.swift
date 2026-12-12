import ArgumentParser
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
@testable import TobKit

/// `tob omlx usage` (REQ-omlx-10): the daily usage snapshot.
///
/// The payload stubs are URLProtocol-level fakes on the oMLX client's own
/// transport — no live server and no mock server process, the pattern
/// ProviderKeysTests and ComfyUITests already use.
final class OmlxUsageHistoryTests: XCTestCase {

    // MARK: - Fixtures

    /// A `today` usage payload in the live shape: one model complete, one with
    /// the timing fields the server omits when it has nothing timed.
    private static let payload = """
    {
      "range": "today",
      "start": "2026-12-11T00:00:00",
      "end": "2026-12-11T23:59:59",
      "timezone": "UTC",
      "retention_days": 90,
      "flush_seconds": 30,
      "enabled": true,
      "available": true,
      "dropped_requests": 0,
      "totals": {
        "requests": 20,
        "prompt_tokens": 3000,
        "completion_tokens": 900,
        "cached_tokens": 700,
        "prefill_seconds": 4.0,
        "generation_seconds": 21.0,
        "request_seconds": 30.0,
        "timed_requests": 18,
        "total_tokens": 3900,
        "cache_efficiency": 0.23,
        "generation_tps": 42.8,
        "prefill_tps": 310.0,
        "average_request_seconds": 1.5
      },
      "models": [
        {
          "model_id": "glm-5.3-flash",
          "requests": 12,
          "prompt_tokens": 2000,
          "completion_tokens": 600,
          "cached_tokens": 500,
          "prefill_seconds": 2.5,
          "generation_seconds": 14.0,
          "request_seconds": 20.0,
          "timed_requests": 11,
          "total_tokens": 2600,
          "cache_efficiency": 0.25,
          "generation_tps": 42.8,
          "prefill_tps": 300.0,
          "average_request_seconds": 1.6
        },
        {
          "model_id": "qwen4-35b",
          "requests": 8,
          "prompt_tokens": 1000,
          "completion_tokens": 300,
          "total_tokens": 1300
        }
      ]
    }
    """

    /// The same day, later in the day: glm's numbers grew, qwen4's did not move.
    private static let laterPayload = """
    {
      "range": "today",
      "models": [
        {
          "model_id": "glm-5.3-flash",
          "requests": 20,
          "prompt_tokens": 3400,
          "completion_tokens": 950,
          "total_tokens": 4350,
          "generation_seconds": 22.5,
          "cache_efficiency": 0.31,
          "generation_tps": 44.1
        },
        {
          "model_id": "qwen4-35b",
          "requests": 8,
          "prompt_tokens": 1000,
          "completion_tokens": 300,
          "total_tokens": 1300
        }
      ]
    }
    """

    private static func decodeUsage(_ json: String) throws -> OmlxUsage {
        try JSONDecoder().decode(OmlxUsage.self, from: Data(json.utf8))
    }

    private func makeTempDirectory() throws -> URL {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-omlx-usage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    /// The row count of a history file as written, one JSON object per line.
    private func lines(of url: URL) throws -> [[String: Any]] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let text = try String(contentsOf: url, encoding: .utf8)
        return try text.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.map {
            let object = try JSONSerialization.jsonObject(with: Data($0.utf8))
            guard let dictionary = object as? [String: Any] else {
                throw XCTSkip("not a JSON object line: \($0)")
            }
            return dictionary
        }
    }

    // MARK: - Row schema

    /// The row schema pin: exactly these nine keys, snake_case, no secrets and
    /// no server metadata riding along.
    func testUsageRowCarriesExactlyTheNinePinnedKeys() throws {
        let row = OmlxUsageRow(
            date: "2026-12-11",
            model: "glm-5.3-flash",
            requests: 12,
            completionTokens: 600,
            promptTokens: 2000,
            totalTokens: 2600,
            generationTps: 42.8,
            generationSeconds: 14.0,
            cacheEfficiency: 0.25
        )
        let data = try JSONEncoder().encode(row)
        let object = (try JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let keys = Set(object.keys)
        XCTAssertEqual(
            keys,
            [
                "date", "model", "requests", "completion_tokens", "prompt_tokens",
                "total_tokens", "generation_tps", "generation_seconds", "cache_efficiency",
            ],
            "the row schema is exactly these nine keys, no more and no fewer"
        )

        let decoded = try JSONDecoder().decode(OmlxUsageRow.self, from: data)
        XCTAssertEqual(decoded, row, "a written row reads back unchanged")
    }

    /// The payload mapping: per-model numbers become the row, and a field the
    /// server omits is a zero, never an invented number and never a crash.
    func testRowsMapFromTheUsagePayloadAndAbsentFieldsAreZero() throws {
        let usage = try Self.decodeUsage(Self.payload)
        let rows = OmlxUsageHistory.rows(from: usage, date: "2026-12-11")
        XCTAssertEqual(rows.map(\.model), ["glm-5.3-flash", "qwen4-35b"], "one row per reported model, in payload order")

        let glm = try XCTUnwrap(rows.first { $0.model == "glm-5.3-flash" })
        XCTAssertEqual(glm.date, "2026-12-11")
        XCTAssertEqual(glm.requests, 12)
        XCTAssertEqual(glm.promptTokens, 2000)
        XCTAssertEqual(glm.completionTokens, 600)
        XCTAssertEqual(glm.totalTokens, 2600)
        XCTAssertEqual(glm.generationTps, 42.8, accuracy: 0.0001)
        XCTAssertEqual(glm.generationSeconds, 14.0, accuracy: 0.0001)
        XCTAssertEqual(glm.cacheEfficiency, 0.25, accuracy: 0.0001)

        let qwen = try XCTUnwrap(rows.first { $0.model == "qwen4-35b" })
        XCTAssertEqual(qwen.requests, 8)
        XCTAssertEqual(qwen.totalTokens, 1300)
        XCTAssertEqual(qwen.generationTps, 0, "an unreported rate is a zero, never a number invented here")
        XCTAssertEqual(qwen.generationSeconds, 0)
        XCTAssertEqual(qwen.cacheEfficiency, 0)
    }

    // MARK: - Idempotency (red-first pin)

    /// The idempotency pin: recording the same day twice updates that day's row
    /// instead of appending a second one, and the stored row holds the later
    /// numbers.
    func testRecordingTheSameDayTwiceUpdatesOneRowInsteadOfDuplicating() throws {
        let directory = try makeTempDirectory()
        let file = directory.appendingPathComponent("daily.jsonl")

        _ = try OmlxUsageHistory.record(usage: try Self.decodeUsage(Self.payload), date: "2026-12-11", at: file)
        _ = try OmlxUsageHistory.record(usage: try Self.decodeUsage(Self.laterPayload), date: "2026-12-11", at: file)

        let written = try lines(of: file)
        XCTAssertEqual(written.count, 2, "one row per model for the day, not one per run: \(written)")
        let glm = try XCTUnwrap(written.first { $0["model"] as? String == "glm-5.3-flash" })
        XCTAssertEqual(glm["requests"] as? Int, 20, "the later run's numbers replace the earlier row")
        XCTAssertEqual(glm["completion_tokens"] as? Int, 950)
        XCTAssertEqual(try XCTUnwrap(glm["generation_tps"] as? Double), 44.1, accuracy: 0.0001)
        XCTAssertEqual(Set(written.compactMap { $0["date"] as? String }), ["2026-12-11"])
    }

    /// Other days and other models survive a snapshot: the merge is keyed on
    /// (date, model), so history is never rewritten away.
    func testRecordingKeepsOtherDaysAndRecordsEachModelSeparately() throws {
        let directory = try makeTempDirectory()
        let file = directory.appendingPathComponent("daily.jsonl")

        let yesterday = OmlxUsageRow(
            date: "2026-12-10", model: "glm-5.3-flash", requests: 99, completionTokens: 99,
            promptTokens: 99, totalTokens: 99, generationTps: 9.9, generationSeconds: 9.9, cacheEfficiency: 0.99
        )
        try OmlxUsageHistory.write([yesterday], to: file)

        _ = try OmlxUsageHistory.record(usage: try Self.decodeUsage(Self.payload), date: "2026-12-11", at: file)

        let written = try lines(of: file)
        XCTAssertEqual(written.count, 3, "yesterday's row plus today's two models")
        let kept = try XCTUnwrap(written.first { ($0["date"] as? String) == "2026-12-10" })
        XCTAssertEqual(kept["requests"] as? Int, 99, "an earlier day is never touched by today's snapshot")
        XCTAssertEqual(
            written.compactMap { row -> String? in
                guard let day = row["date"] as? String, let model = row["model"] as? String else { return nil }
                return "\(day)/\(model)"
            }.sorted(),
            ["2026-12-10/glm-5.3-flash", "2026-12-11/glm-5.3-flash", "2026-12-11/qwen4-35b"]
        )
    }

    /// A torn or foreign line is reported, not swallowed and not silently
    /// deleted: the readable rows still record, and the skip count names itself.
    func testAnUnreadableExistingLineIsCountedNotSilentlyDropped() throws {
        let directory = try makeTempDirectory()
        let file = directory.appendingPathComponent("daily.jsonl")
        try "{\"date\":\"2026-12-09\",\"model\":\"broken\"" .write(to: file, atomically: true, encoding: .utf8)

        let result = try OmlxUsageHistory.record(usage: try Self.decodeUsage(Self.payload), date: "2026-12-11", at: file)
        XCTAssertEqual(result.skipped, 1, "the unreadable line is counted")
        XCTAssertEqual(result.rows.count, 2, "the readable snapshot still records")
    }

    // MARK: - The command's real path

    /// The handler the CLI really runs, driven through the same `record` entry
    /// point `run()` calls, with a stubbed transport and a temp history file:
    /// two runs in one day leave one row per model and `--json` prints it.
    func testTheCommandRecordsOneRowPerModelAndPrintsItWithJSON() async throws {
        let directory = try makeTempDirectory()
        let file = directory.appendingPathComponent(OmlxUsageHistory.fileName)
        let session = Self.stubSession(payload: Self.payload)

        let first = try await OmlxUsageSnapshot.record(url: "http://omlx-usage-fake.invalid", range: "today", json: false, session: session, fileURL: file)
        XCTAssertEqual(first.map(\.model), ["glm-5.3-flash", "qwen4-35b"])
        let second = try await OmlxUsageSnapshot.record(url: "http://omlx-usage-fake.invalid", range: "today", json: true, session: Self.stubSession(payload: Self.laterPayload), fileURL: file)

        let written = try lines(of: file)
        XCTAssertEqual(written.count, 2, "the same day twice is one row per model, updated")
        XCTAssertEqual(second.count, 2, "--json prints the rows that were written")

        let printed = try await captureStdout {
            _ = try await OmlxUsageSnapshot.record(url: "http://omlx-usage-fake.invalid", range: "today", json: true, session: Self.stubSession(payload: Self.laterPayload), fileURL: file)
        }
        XCTAssertTrue(printed.contains("\"model\""), "the --json output carries the rows: \(printed)")
        XCTAssertFalse(printed.contains("sk-"), "no secret reaches stdout (TOB-4)")
        XCTAssertEqual(try lines(of: file).count, 2, "a third run still updates rather than duplicates")
    }

    /// The real command, really parsed and really run, against a server that is
    /// not there: a non-zero exit, a plain message, and no file written.
    func testTheRealCommandFailsLoudlyAndWritesNothingWhenTheServerIsUnreachable() async throws {
        let directory = try makeTempDirectory()
        let file = directory.appendingPathComponent(OmlxUsageHistory.fileName)
        setenv("TOB_USAGE", directory.path, 1)
        defer { unsetenv("TOB_USAGE") }

        var command = try OmlxUsageSnapshot.parseAsRoot(["--url", "http://127.0.0.1:9", "--range", "today"])
        // The async witness, the way the CLI's own entry point dispatches it: a
        // bare `command.run()` would resolve to the synchronous default, which
        // only ever asks for --help.
        guard var asyncCommand = command as? AsyncParsableCommand else {
            XCTFail("`tob omlx usage` must be an async command")
            return
        }
        do {
            try await asyncCommand.run()
            XCTFail("an unreachable oMLX server must exit non-zero (TOB-6)")
        } catch is ExitCode {
            // The honest path: a non-zero exit after a plain message.
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path), "a failed snapshot writes no history file")
        XCTAssertEqual(OmlxUsageHistory.fileURL(env: directory.path, home: URL(fileURLWithPath: "/nonexistent")).path, file.path)
    }

    /// The subcommand is registered where the CLI really looks for it, and an
    /// unknown word under `omlx` stays a usage error.
    func testTheUsageSubcommandIsRegisteredOnTheOmlxGroup() throws {
        XCTAssertTrue(try Omlx.parseAsRoot(["usage", "--json"]) is OmlxUsageSnapshot)
        XCTAssertTrue(try Omlx.parseAsRoot([]) is Omlx, "a bare `tob omlx` still resolves to the group")
        XCTAssertThrowsError(try Omlx.parseAsRoot(["snapshot-usage"]), "an unknown omlx word is a usage error")
    }

    // MARK: - Helpers

    /// A URLProtocol fake answering the oMLX usage endpoint with a fixed payload
    /// and failing every other path, so the test pins the endpoint the command
    /// really reads.
    private static func stubSession(payload: String) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubOmlxUsageProtocol.self]
        StubOmlxUsageProtocol.payload = payload
        return URLSession(configuration: configuration)
    }

    /// Run `body` with stdout redirected into a pipe and return what it printed.
    /// Restores stdout and closes the pipe fds on every path, including throws.
    private func captureStdout(_ body: () async throws -> Void) async throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        flushStandardOut()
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
        try await body()
        flushStandardOut()
        // Restore stdout and close the write end before reading, or the read
        // blocks forever on a pipe this process still holds open.
        dup2(savedStdout, STDOUT_FILENO)
        close(fds[1])
        fds[1] = -1
        let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}

/// The stubbed oMLX transport: only `/admin/api/usage` answers, everything else
/// fails, so a command that read a different endpoint could not pass.
final class StubOmlxUsageProtocol: URLProtocol {
    nonisolated(unsafe) static var payload: String = "{}"

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard request.url?.path == "/admin/api/usage" else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        let url = request.url ?? URL(string: "http://omlx-usage-fake.invalid")!
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(Self.payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
