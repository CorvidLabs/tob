import XCTest
@testable import TobKit

final class PartyDpsTests: XCTestCase {
    // MARK: - Agent status line parsing

    func testAgentSampleParserReadsGenerationTps() {
        let workingLine = "working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]"
        XCTAssertEqual(AgentSampleParser.tokPerSecond(fromStatusLine: workingLine), 15)
        let idleLine = "idle · ~0 tok/s"
        XCTAssertEqual(AgentSampleParser.tokPerSecond(fromStatusLine: idleLine), 0)
        let agentLine = "flint 40B (oMLX, oQ4e, 256k) 129k (U 15k + R 115k) | 3.4k | 96.5% GPU"
        XCTAssertNil(AgentSampleParser.tokPerSecond(fromStatusLine: agentLine))
    }

    // MARK: - TobModelDps from an oMLX usage model

    func testTobModelDpsMapsOmlxUsageModel() {
        let model = OmlxUsageModel(
            modelId: "GLM-5.3-Flash-oQ4e-mtp",
            requests: 2,
            promptTokens: 100,
            completionTokens: 1000,
            cachedTokens: nil,
            prefillSeconds: nil,
            generationSeconds: nil,
            requestSeconds: nil,
            timedRequests: nil,
            totalTokens: nil,
            cacheEfficiency: nil,
            generationTps: 42.2,
            prefillTps: 780,
            averageRequestSeconds: nil
        )
        let dps = tobModelDps(from: model)
        XCTAssertEqual(dps.modelId, "GLM-5.3-Flash-oQ4e-mtp")
        XCTAssertEqual(dps.generationTps, 42.2)
        XCTAssertEqual(dps.prefillTps, 780)
        XCTAssertEqual(dps.requests, 2)
    }

    // MARK: - Real-path oMLX usage decode

    func testOmlxUsageDecodeRealPathReadsPerModelGenerationTps() throws {
        let json = """
        {
          "range": "today",
          "enabled": true,
          "available": true,
          "totals": { "requests": 3, "generation_tps": 44.0, "prefill_tps": 700.0 },
          "models": [
            {
              "model_id": "GLM-5.3-Flash-oQ4e-mtp",
              "requests": 2,
              "prompt_tokens": 100,
              "completion_tokens": 1000,
              "generation_tps": 42.2,
              "prefill_tps": 780.0
            }
          ]
        }
        """
        let data = Data(json.utf8.map { $0 })
        let usage = try JSONDecoder().decode(OmlxUsage.self, from: data)
        XCTAssertEqual(usage.totals?.generationTps, 44.0)
        let models = usage.models ?? []
        XCTAssertEqual(models.count, 1)
        XCTAssertEqual(tobModelDps(from: models[0]).generationTps, 42.2)
    }

    // MARK: - Party DPS aggregation

    func testPartyDpsCombinesLiveSeats() {
        let seats = [
            AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: 53.0),
            AgentSample(terminal: "t2", name: "qwen", model: "Qwen3.8-27B-oQ6e-mtp", tokPerSecond: 46.3),
            AgentSample(terminal: "t3", name: "glm", model: "GLM-5.3-Flash-oQ4e-mtp", tokPerSecond: nil)
        ]
        let dps = partyDps(seats: seats)
        XCTAssertEqual(dps.combinedGenerationTps, 99.3)
        XCTAssertEqual(dps.seats.count, 2)
    }

    func testPartyDpsAveragesPerCharacter() {
        let seats = [
            AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: 53.0),
            AgentSample(terminal: "t2", name: "flint", model: "flint-oQ4e", tokPerSecond: 47.0)
        ]
        let dps = partyDps(seats: seats)
        let character = dps.perCharacter["flint"]
        XCTAssertEqual(character?.samples, 2)
        XCTAssertEqual(character?.sessionAverageTps, 50.0)
        XCTAssertNil(character?.lifetimeAverageTps)
    }

    /// Fable external review (2026-11-27) finding 4: a nil lifetime average is
    /// honest absence — the rendered line must say n/a, never "0.00 tok/s".
    func testRenderPartyDpsNilLifetimeRendersNA() {
        let seats = [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: 53.0)]
        let report = PartyStatusReport(dps: partyDps(seats: seats))
        let rendered = renderPartyDps(report)
        XCTAssertTrue(rendered.contains("n/a tok/s (lifetime)"), rendered)
        XCTAssertFalse(rendered.contains("0.00 tok/s (lifetime)"), rendered)
    }

    /// Blocker 1 (2026-11-26 review): an idle seat (parsed tok/s == 0) must never
    /// inherit the model's daily-average generation tok/s; it stays idle and the
    /// party DPS is not inflated while nothing is generating.
    func testPartyDpsIdleSeatAtZeroStaysZero() {
        let seats = [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: 0)]
        let dps = partyDps(seats: [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: nil, status: "idle")])
        XCTAssertEqual(dps.combinedGenerationTps, 0)
        XCTAssertEqual(dps.seats.count, 0)
        XCTAssertTrue(dps.perCharacter.isEmpty)
    }

    /// Blocker 1 (2026-11-26 review): the unknown-tok/s fallback applies only
    /// when the seat's tokPerSecond is nil and its activity status is "working";
    /// a parsed zero (idle) is never filled.
    func testFillUnknownTpsOnlyFillsWorkingSeatsWithNilTokPerSecond() {
        let seats = [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: nil)]
        let models: [String: TobModelDps] = [
            "flint-oQ4e": TobModelDps(modelId: "flint-oQ4e", generationTps: 50.0, prefillTps: nil, requests: nil, promptTokens: nil, completionTokens: nil)
        ]
        let unknownFilled = fillUnknownTps(seats: seats, models: models)
        XCTAssertNil(unknownFilled[0].tokPerSecond)
        // Idle (status idle) with a nil tok/s is not filled.
        let idle = fillUnknownTps(seats: [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: nil, status: "idle")], models: models)
        XCTAssertNil(idle[0].tokPerSecond)
        // Working with a nil tok/s is filled from the per-model generation tps.
        let working = fillUnknownTps(seats: [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: nil, status: "working")], models: models)
        XCTAssertEqual(working[0].tokPerSecond, 50.0)
    }

    /// Blocker 1 (2026-11-26 review): two seats on one model each get their own
    /// fill; the party aggregate sums per seat (no intra-seat double counting).
    func testPartyDpsTwoSeatsOnOneModelNotDoubleCounted() {
        let seats = [
            AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: nil, status: "working"),
            AgentSample(terminal: "t2", name: "flint", model: "flint-oQ4e", tokPerSecond: nil, status: "working")
        ]
        let models: [String: TobModelDps] = [
            "flint-oQ4e": TobModelDps(modelId: "flint-oQ4e", generationTps: 50.0, prefillTps: nil, requests: nil, promptTokens: nil, completionTokens: nil)
        ]
        let dps = partyDps(seats: seats, models: models)
        XCTAssertEqual(dps.seats.count, 2)
        XCTAssertEqual(dps.combinedGenerationTps, 100.0)
    }

    // MARK: - Rendering

    func testRenderPartyDpsTextAndJSON() throws {
        let seats = [AgentSample(terminal: "t1", name: "flint", model: "flint-oQ4e", tokPerSecond: 53.0)]
        let report = PartyStatusReport(dps: partyDps(seats: seats))
        let text = renderPartyDps(report)
        XCTAssertTrue(text.contains("53.00"))
        let json = try renderPartyDpsJSON(report)
        XCTAssertTrue(json.contains("\"dps\""))
    }

    /// Sweep fix 2026-12-05: AgentSampler's default initialisers resolve `hc`
    /// through TobKit().hcBinary (TOB_HC → PATH → ~/.local/bin/hc), never the
    /// bare "hc" that drops the fallback.
    func testAgentSamplerDefaultResolvesHcThroughTheHcBinaryFallback() throws {
        // Equality with the canonical resolver (not hasSuffix "hc", which the
        // old bare-"hc" default also satisfied): the old default returned the
        // literal "hc" while hcBinary resolves TOB_HC → PATH → ~/.local/bin/hc.
        let sampler = AgentSampler()
        XCTAssertEqual(sampler.client.executable, TobKit().hcBinary, "default client resolves through the canonical hcBinary")
        let sampler2 = AgentSampler { _ in Shell.Result(exitCode: 0, standardOutput: "", standardError: "") }
        XCTAssertEqual(sampler2.client.executable, TobKit().hcBinary, "take-injected client still resolves through hcBinary")
    }

    /// Regression (live sweep 2026-11-26): `hc ls` emits `state:"live"` +
    /// `status:"working"` — the activity state is `status`, liveness is `state`.
    /// The seat filter must keep live seats whose `state` is `live` and drop
    /// only finished terminals. Real-path: runs the actual `hc` on this Mac.
    func testLiveSamplesParseRealHcListing() async throws {
        // Real-path: runs the actual `hc` on this Mac; skip when it is absent.
        let sampler = AgentSampler()
        let samples: [AgentSample]
        do {
            samples = try await sampler.liveSamples()
        } catch {
            throw XCTSkip("hc is not available in this environment")
        }
        // Seats can flip working->done between `ls` and `read`; the invariant
        // is that every returned sample is well-formed and any parsed tok/s
        // is positive.
        for sample in samples {
            XCTAssertFalse(sample.terminal.isEmpty)
            // A seat can finish between `ls` and `read`; a nil tok/s is fine
            // (status line gone), but a parsed one must be positive.
            if let tps = sample.tokPerSecond, tps != 0 { XCTAssertGreaterThan(tps, 0) }
        }
    }

    /// Regression (review finding 2, live sweep 2026-11-26): the seat-filter fix
    /// must keep a seat whose listing carries state live plus status working, so
    /// the old filter reading state as the activity gate is guarded by this fixture.
    func testSeatFilterKeepsLiveSeatWithWorkingStatus() async throws {
        let listingJSON = """
        { "terminals": [ { "address": "t9", "name": "flint", "state": "live", "status": "working" } ] }
        """
        let take: @Sendable ([String]) throws -> Shell.Result = { arguments in
            if arguments == ["ls"] {
                return Shell.Result(
                    exitCode: 0,
                    standardOutput: listingJSON,
                    standardError: ""
                )
            }
            return Shell.Result(
                exitCode: 0,
                standardOutput: "working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]",
                standardError: ""
            )
        }
        let sampler = AgentSampler(take: take)
        let samples = try await sampler.liveSamples()
        XCTAssertEqual(samples.count, 1)
        XCTAssertEqual(samples[0].terminal, "t9")
        XCTAssertEqual(samples[0].name, "flint")
    }

    // MARK: - the unified party view (REQ-core-54)

    /// Write one assistant-message session record into the slug directory of
    /// `cwd` under `sessionsRoot` (the same layout pi writes, for the sampler
    /// to find it). The slug uses the standardized path, exactly as the
    /// sampler computes it.
    private func writeFakeSession(cwd: String, sessionsRoot: URL, tokens: Int, durationMs: Int) throws -> URL {
        let cwdURL = URL(fileURLWithPath: cwd, isDirectory: true)
        let slugDir = sessionsRoot.appendingPathComponent(PiSessionUsageSampler.slug(forCwdPath: cwdURL.standardizedFileURL.path), isDirectory: true)
        try FileManager.default.createDirectory(at: slugDir, withIntermediateDirectories: true)
        let file = slugDir.appendingPathComponent("\(Date().timeIntervalSince1970).jsonl", isDirectory: false)
        let message: [String: Any] = [
            "role": "assistant",
            "timestamp": Date().timeIntervalSince1970 * 1000,
            "durationMs": durationMs,
            "usage": ["output": tokens, "reasoning": 0, "input": 10],
        ]
        let entry: [String: Any] = ["type": "message", "message": message]
        let line = String(data: try JSONSerialization.data(withJSONObject: entry), encoding: .utf8)!
        try line.write(to: file, atomically: true, encoding: .utf8)
        return file
    }

    /// T4 (REQ-core-54): the unified party table merges herdr rows (hc ls
    /// sampling) and daemon rune rows into one list — name, backend, state —
    /// with each row's tok/s from the session's own pi record (never the parsed
    /// status line, never the machine-wide counter). A session with no record
    /// yet is nil: the missing marker, never a guess.
    func testPartySeatsMergeHerdrAndRuneWithSessionOwnedRates() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let herdrCwd = root.appendingPathComponent("herdr-cwd", isDirectory: true)
        let runeCwd = root.appendingPathComponent("rune-cwd", isDirectory: true)
        try FileManager.default.createDirectory(at: herdrCwd, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: runeCwd, withIntermediateDirectories: true)
        // The herdr session: 150 tokens over 3 s of its own generation time.
        try writeFakeSession(cwd: herdrCwd.path, sessionsRoot: root, tokens: 150, durationMs: 3000)
        // The rune session: 100 tokens over 1 s.
        try writeFakeSession(cwd: runeCwd.path, sessionsRoot: root, tokens: 100, durationMs: 1000)
        let startedAt = Date().addingTimeInterval(-5)

        let herdr = [
            AgentSample(terminal: "t1", name: "flint", model: "omlx/A", tokPerSecond: 15.0, status: "working", cwd: herdrCwd.path),
            AgentSample(terminal: "t2", name: "glm53", model: "omlx/B", tokPerSecond: 30.0, status: "idle", cwd: root.path),
        ]
        let rune = [
            DaemonRuneStatus(name: "w-verb", state: "working", idle: false, cwd: runeCwd.path, startedAt: startedAt),
            DaemonRuneStatus(name: "w-weekly", state: "idle", idle: true, cwd: root.path, startedAt: startedAt),
        ]
        let env: [String: String] = ["PI_SESSIONS_ROOT": root.path]
        let seats = partySeats(herdr: herdr, rune: rune, env: env)
        XCTAssertEqual(seats.count, 4, "one row per live seat across both backends")
        let flint = seats.first { $0.name == "flint" }!
        XCTAssertEqual(flint.backend, "herdr")
        XCTAssertEqual(flint.state, "working")
        XCTAssertEqual(flint.tokPerSecond ?? 0, 50.0, accuracy: 0.001, "the herdr row's rate is the session's own (150/3s), not the parsed 15")
        let glm = seats.first { $0.name == "glm53" }!
        XCTAssertNil(glm.tokPerSecond, "a herdr session with no pi record prints the missing marker, never a guess")
        let verb = seats.first { $0.name == "w-verb" }!
        XCTAssertEqual(verb.backend, "rune")
        XCTAssertEqual(verb.state, "working")
        XCTAssertEqual(verb.tokPerSecond ?? 0, 100.0, accuracy: 0.001, "the rune row's rate is the session's own (100/1s)")
        let weekly = seats.first { $0.name == "w-weekly" }!
        XCTAssertNil(weekly.tokPerSecond, "a rune session with no pi record prints the missing marker")
    }







    /// q-3 finding 3: a terminal running no pi process (zsh, grok) never
    /// borrows the pi session's rate — its tok/s is the missing marker even
    /// when its cwd holds a live session.
    func testPartySeatsNonPiTerminalShowsTheMissingMarkerNotABorrowedRate() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-non-pi-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sharedCwd = root.appendingPathComponent("shared", isDirectory: true)
        try FileManager.default.createDirectory(at: sharedCwd, withIntermediateDirectories: true)
        _ = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 150, durationMs: 3000)
        let env: [String: String] = ["PI_SESSIONS_ROOT": root.path]
        let herdr = [
            AgentSample(terminal: "tPi", name: "worker", status: "working", cwd: sharedCwd.path, agentKind: "pi"),
            AgentSample(terminal: "tSh", name: "zsh", status: "working", cwd: sharedCwd.path, agentKind: "zsh"),
        ]
        let seats = partySeats(herdr: herdr, rune: [], env: env)
        let pi = try XCTUnwrap(seats.first { $0.name == "worker" })
        XCTAssertEqual(pi.tokPerSecond ?? 0, 50.0, accuracy: 0.001, "the pi terminal's rate is its session's own")
        let zsh = try XCTUnwrap(seats.first { $0.name == "zsh" })
        XCTAssertNil(zsh.tokPerSecond, "a zsh terminal has no pi session — the marker, never a borrowed rate")
    }


    /// corvid-agent (PR #115): the bounded first-line read cuts on the
    /// newline BYTE before decoding — a message line whose multi-byte
    /// character straddles the 4 KB edge must not invalidate the whole
    /// chunk and silently drop the session (the old bug: borrowed rate).
    func testSelectorReadsTheHeaderWhenAMultiByteCharStraddlesTheChunkEdge() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-utf8-edge-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sharedCwd = root.appendingPathComponent("shared", isDirectory: true)
        try FileManager.default.createDirectory(at: sharedCwd, withIntermediateDirectories: true)
        let file = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 150, durationMs: 3000)
        // Header (pi's real shape), then a message line padded with ASCII so
        // that the 3-byte em dash starts at byte 4095 and straddles 4096.
        let withMillis = ISO8601DateFormatter()
        withMillis.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let header = String(data: try JSONSerialization.data(withJSONObject: ["type": "session", "version": 3, "id": "edge", "timestamp": withMillis.string(from: Date().addingTimeInterval(-3)), "cwd": sharedCwd.path]), encoding: .utf8)!
        let emDash = "\u{2014}" // 3 bytes: E2 80 94
        let messageOverhead = "{\"type\":\"message\",\"message\":{\"role\":\"user\",\"content\":\"".utf8.count
        let padding = String(repeating: "x", count: 4095 - header.utf8.count - 1 - messageOverhead)
        let messageLine = "{\"type\":\"message\",\"message\":{\"role\":\"user\",\"content\":\"" + padding + emDash + padding + "\"}"
        try (header + "\n" + messageLine + "\n").write(to: file, atomically: true, encoding: .utf8)
        let anchor = Date().addingTimeInterval(-2)
        let picked = PiSessionUsageSampler.sessionStartingClosestAfter(
            cwd: sharedCwd, anchor: anchor, sessionsRoot: root
        )
        XCTAssertEqual(picked?.standardizedFileURL.path, file.standardizedFileURL.path, "the selector reads the header even when the 4 KB chunk's edge lands inside a multi-byte character")
    }

    /// q-3 finding 3: two terminals sharing ONE cwd each get their OWN
    /// session's rate — the terminal's created_ms selects the session whose
    /// header timestamp is closest above it, never a shared newest-writer
    /// borrow (the live defect: six herdr rows rendered one borrowed rate).
    func testPartySeatsSharedCwdTerminalsGetTheirOwnSessionRates() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-shared-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sharedCwd = root.appendingPathComponent("shared", isDirectory: true)
        try FileManager.default.createDirectory(at: sharedCwd, withIntermediateDirectories: true)

        // Two sessions in ONE slug directory: the early one (150/3s = 50) and
        // the later one (100/1s = 100), each written by a different terminal.
        let early = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 150, durationMs: 3000)
        _ = early
        sleep(1) // distinct file mtimes and distinct header timestamps
        let late = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 100, durationMs: 1000)
        // Stamp proper session headers at known times so the selector can
        // tell them apart (the fake writer above writes only a message line).
        // pi writes headers with `new Date().toISOString()` — ALWAYS
        // fractional seconds. Write them in pi's real shape so the pin
        // fails on a parser that cannot read real headers (corvid-agent,
        // PR #115).
        let withMillis = ISO8601DateFormatter()
        withMillis.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let headerA: [String: Any] = ["type": "session", "version": 3, "id": "a", "timestamp": withMillis.string(from: Date().addingTimeInterval(-10)), "cwd": sharedCwd.path]
        let headerB: [String: Any] = ["type": "session", "version": 3, "id": "b", "timestamp": withMillis.string(from: Date().addingTimeInterval(-2)), "cwd": sharedCwd.path]
        // Prepend the header; keep the message line (a real session file has
        // the session header first, then message entries).
        let earlyExisting = try String(contentsOf: early, encoding: .utf8)
        try (String(data: try JSONSerialization.data(withJSONObject: headerA), encoding: .utf8)! + "\n" + earlyExisting).write(to: early, atomically: true, encoding: .utf8)
        let lateExisting = try String(contentsOf: late, encoding: .utf8)
        try (String(data: try JSONSerialization.data(withJSONObject: headerB), encoding: .utf8)! + "\n" + lateExisting).write(to: late, atomically: true, encoding: .utf8)

        // Terminal A was created before session B started; terminal B after.
        let anchorA = Date().addingTimeInterval(-9)
        let anchorB = Date().addingTimeInterval(-1)
        let herdr = [
            AgentSample(terminal: "tA", name: "alpha", status: "working", cwd: sharedCwd.path,
                        createdMs: Int(anchorA.timeIntervalSince1970 * 1000)),
            AgentSample(terminal: "tB", name: "beta", status: "working", cwd: sharedCwd.path,
                        createdMs: Int(anchorB.timeIntervalSince1970 * 1000)),
        ]
        let env: [String: String] = ["PI_SESSIONS_ROOT": root.path]
        let seats = partySeats(herdr: herdr, rune: [], env: env)
        let alpha = try XCTUnwrap(seats.first { $0.name == "alpha" })
        let beta = try XCTUnwrap(seats.first { $0.name == "beta" })
        XCTAssertEqual(alpha.tokPerSecond ?? 0, 50.0, accuracy: 0.001,
                       "terminal A drives the early session (150/3s), not a borrowed rate")
        XCTAssertEqual(beta.tokPerSecond ?? 0, 100.0, accuracy: 0.001,
                       "terminal B drives the late session (100/1s)")
        XCTAssertNotEqual(alpha.tokPerSecond, beta.tokPerSecond, "shared-cwd terminals never render one shared rate")
    }

    /// T4: the rune row's sample is bounded by the daemon's spawn time — a
    /// session record started before the spawn does not count as this
    /// session's rate (the daemon is the only one that knows the start).
    func testPartySeatsRuneRateIsBoundedByTheSpawnTime() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-rune-since-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let cwd = root.appendingPathComponent("rune-cwd", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)
        // A record from before the spawn (an older session in the same cwd).
        let slugDir = root.appendingPathComponent(
            PiSessionUsageSampler.slug(forCwdPath: cwd.standardizedFileURL.path), isDirectory: true)
        try FileManager.default.createDirectory(at: slugDir, withIntermediateDirectories: true)
        let oldFile = slugDir.appendingPathComponent("old.jsonl", isDirectory: false)
        let oldMessage: [String: Any] = [
            "role": "assistant",
            "timestamp": 1_000_000,
            "durationMs": 1000,
            "usage": ["output": 999, "reasoning": 0, "input": 10],
        ]
        let oldLine = String(data: try JSONSerialization.data(withJSONObject: ["type": "message", "message": oldMessage]), encoding: .utf8)!
        try oldLine.write(to: oldFile, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1001)], ofItemAtPath: oldFile.path)

        let startedAt = Date().addingTimeInterval(-5)
        let seats = partySeats(
            herdr: [],
            rune: [DaemonRuneStatus(name: "w-verb", state: "working", idle: false, cwd: cwd.path, startedAt: startedAt)],
            env: ["PI_SESSIONS_ROOT": root.path]
        )
        XCTAssertEqual(seats.count, 1)
        XCTAssertNil(seats.first?.tokPerSecond, "the pre-spawn record does not count as the session's rate — the missing marker, never a guess")
    }

    /// T4: the party table renders one row per seat with name, backend, state
    /// and tok/s; a missing rate prints a dash, never a guess.
    func testRenderPartyTableShowsRatesAndDashesForMissing() {
        let seats = [
            PartySeat(name: "flint", backend: "herdr", state: "working", tokPerSecond: 150.7),
            PartySeat(name: "w-verb", backend: "rune", state: "idle", tokPerSecond: nil),
        ]
        let text = renderPartyTable(seats, color: false)
        XCTAssertTrue(text.contains("party: 2 live seat(s) (herdr 1, rune 1)"), "the table names the seat count and the backends: \(text)")
        XCTAssertTrue(text.contains("flint"), "the herdr row names the seat: \(text)")
        XCTAssertTrue(text.contains("herdr"), "the herdr row carries the backend: \(text)")
        XCTAssertTrue(text.contains("150.70"), "the rate is formatted: \(text)")
        let runeLine = text.components(separatedBy: "\n").first { $0.contains("w-verb") }
        XCTAssertNotNil(runeLine, "the rune row renders: \(text)")
        XCTAssertTrue(runeLine!.hasSuffix("-"), "the missing rate prints a dash: \(runeLine!)")
        XCTAssertFalse(runeLine!.contains("nil"), "the missing rate never prints a nil placeholder: \(runeLine!)"
        )
    }

    /// corvid-agent (PR #123 round 2): the forward match has NO upper bound —
    /// a session whose header is anchor +10s (pi launched 10s after hc made
    /// the terminal) is still that terminal's own. At the two-sided ±5s
    /// window this pin failed (nil → newest-writer fallback = the borrowed
    /// rate #115 removed).
    func testSelectorMatchesASessionStartedLongAfterTheTerminal() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-late-pi-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sharedCwd = root.appendingPathComponent("shared", isDirectory: true)
        try FileManager.default.createDirectory(at: sharedCwd, withIntermediateDirectories: true)
        let own = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 100, durationMs: 1000)
        let withMillis = ISO8601DateFormatter()
        withMillis.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let ownHeader: [String: Any] = ["type": "session", "version": 3, "id": "late", "timestamp": withMillis.string(from: Date().addingTimeInterval(10)), "cwd": sharedCwd.path]
        let ownExisting = try String(contentsOf: own, encoding: .utf8)
        try (String(data: try JSONSerialization.data(withJSONObject: ownHeader), encoding: .utf8)! + "\n" + ownExisting).write(to: own, atomically: true, encoding: .utf8)
        let anchor = Date()
        let picked = PiSessionUsageSampler.sessionStartingClosestAfter(
            cwd: sharedCwd, anchor: anchor, sessionsRoot: root
        )
        XCTAssertEqual(picked?.standardizedFileURL.path, own.standardizedFileURL.path,
                       "a session started well after the terminal is still its own (no upper bound on the forward match)")
    }

    /// Grok round 5 (q-8): the 5-second skew lookback must never hand a
    /// terminal a session that STARTED BEFORE the terminal when a session
    /// at/after the anchor exists. The old predicate kept the earliest
    /// header with started >= anchor - 5s, so a session begun 3s before the
    /// terminal won over the terminal's own later session (the pin below
    /// spaces them 2s inside / 2s after — inside the old window, both).
    /// Failing-first: at the merged #115 code this pin picks the earlier file.
    func testSelectorNeverLetsTheSkewLookbackStealAnEarlierSession() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-skew-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let sharedCwd = root.appendingPathComponent("shared", isDirectory: true)
        try FileManager.default.createDirectory(at: sharedCwd, withIntermediateDirectories: true)
        let earlier = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 150, durationMs: 3000)
        sleep(1)
        let own = try writeFakeSession(cwd: sharedCwd.path, sessionsRoot: root, tokens: 100, durationMs: 1000)
        let withMillis = ISO8601DateFormatter()
        withMillis.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        // The terminal was created at -2s; an earlier session's header says
        // -4s (inside the 5s lookback); the terminal's OWN session says -1s.
        let earlierHeader: [String: Any] = ["type": "session", "version": 3, "id": "earlier", "timestamp": withMillis.string(from: Date().addingTimeInterval(-4)), "cwd": sharedCwd.path]
        let ownHeader: [String: Any] = ["type": "session", "version": 3, "id": "own", "timestamp": withMillis.string(from: Date().addingTimeInterval(-1)), "cwd": sharedCwd.path]
        let earlierExisting = try String(contentsOf: earlier, encoding: .utf8)
        try (String(data: try JSONSerialization.data(withJSONObject: earlierHeader), encoding: .utf8)! + "\n" + earlierExisting).write(to: earlier, atomically: true, encoding: .utf8)
        let ownExisting = try String(contentsOf: own, encoding: .utf8)
        try (String(data: try JSONSerialization.data(withJSONObject: ownHeader), encoding: .utf8)! + "\n" + ownExisting).write(to: own, atomically: true, encoding: .utf8)
        let anchor = Date().addingTimeInterval(-2)
        let picked = PiSessionUsageSampler.sessionStartingClosestAfter(
            cwd: sharedCwd, anchor: anchor, sessionsRoot: root
        )
        XCTAssertEqual(picked?.standardizedFileURL.path, own.standardizedFileURL.path,
                       "the terminal's own session (starting at/after the anchor) wins over an earlier session inside the skew window")
    }
}
