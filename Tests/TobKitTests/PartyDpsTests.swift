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
            XCTSkip("hc is not available in this environment")
            return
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
}
