// XpSourcesTests: Leif's XP change (2026-12-10, REQ-core-26/38/41) — the
// classic big curve, the xp.toml weights, the confidence scaling, the
// name map, and the two runtime sources' honesty rules (a shared model
// total pays no seat; a borrowed tok/s pays nothing; nil is nil).

import XCTest
@testable import tob
@testable import TobKit

final class XpSourcesTests: XCTestCase {
    // MARK: - the classic curve (REQ-core-26)

    /// The classic thresholds are pinned: level 1 begins at 0, level 2 at 83,
    /// level 3 at 174, level 10 at 1154, level 50 at 101333, level 92 at
    /// 6517253, level 99 at 13034431 — and the cap never yields a level above 99.
    func testClassicCurveThresholdsArePinned() {
        let expectations: [(level: Int, threshold: Int)] = [
            (1, 0), (2, 83), (3, 174), (10, 1_154), (50, 101_333), (92, 6_517_253), (99, 13_034_431),
        ]
        for (level, threshold) in expectations {
            XCTAssertEqual(CharacterMath.classicXP(forLevel: level), threshold, "level \(level)")
        }
        XCTAssertEqual(CharacterMath.level(forXp: 0, curve: "classic", base: 100), 1, "level 1 begins at 0 xp")
        XCTAssertEqual(CharacterMath.level(forXp: 82, curve: "classic", base: 100), 1)
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 1, curve: "classic", base: 100), 83)
        XCTAssertEqual(CharacterMath.level(forXp: 83, curve: "classic", base: 100), 2)
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 2, curve: "classic", base: 100), 174)
        XCTAssertEqual(CharacterMath.level(forXp: 13_034_431, curve: "classic", base: 100), 99, "the level-99 threshold reaches the cap")
        XCTAssertEqual(CharacterMath.level(forXp: 99_000_000, curve: "classic", base: 100), 99, "the cap never yields a level above 99")
        XCTAssertEqual(CharacterMath.xpNext(forLevel: 99, curve: "classic", base: 100), 13_034_431)
    }

    /// The flint extract still computes level 0 and 85 XP at `curve: sqrt`
    /// (the v0 criterion); on the default classic curve the same extract is
    /// level 2 with xp_next 174.
    func testFlintExtractStillComputesLevel0And85XpAtCurveSqrt() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("docs/evidence/flint-scores.jsonl", isDirectory: false)
        let rows = try CharacterEvidence.loadScorecardRows(from: url)
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let source = CharacterSource(scorecardPath: url.path, rowCount: rows.count)

        let sqrt = try CharacterConfig(curve: "sqrt", base: 100)
        let sqrtState = CharacterCompute.state(character: flint, rows: rows, source: source, config: sqrt)
        XCTAssertEqual(sqrtState.xp, 85, "the extract's award math is unchanged")
        XCTAssertEqual(sqrtState.level, 0, "85 xp is level 0 at curve sqrt")
        XCTAssertEqual(sqrtState.xpNext, 100)

        let classic = CharacterCompute.state(character: flint, rows: rows, source: source)
        XCTAssertEqual(classic.xp, 85)
        XCTAssertEqual(classic.level, 2, "85 xp clears the level-2 threshold (83) on the classic curve")
        XCTAssertEqual(classic.xpNext, 174)
    }

    /// `curve: linear` is refused and `curve: classic` accepted; the default
    /// is the classic curve.
    func testCurveValidationAcceptsSqrtAndClassicOnly() throws {
        XCTAssertEqual(try CharacterConfig(curve: "classic").curve, "classic")
        XCTAssertEqual(try CharacterConfig(curve: "sqrt").curve, "sqrt")
        XCTAssertEqual(CharacterConfig.default.curve, "classic", "the classic curve is the default (Leif's XP change)")
        do {
            _ = try CharacterConfig(curve: "linear")
            XCTFail("linear must be refused")
        } catch let error as CharacterError {
            guard case .badConfig(let key, let value, _) = error else { return XCTFail("expected badConfig, got \(error)") }
            XCTAssertEqual(key, "level_curve.curve")
            XCTAssertEqual(value, "linear")
        }
    }

    // MARK: - xp.toml (REQ-core-38)

    func testMissingFileMeansTheShippedDefaults() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-defaults-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let config = try XpSourcesConfig.load(env: ["TOB_CONFIG_HOME": home.path])
        XCTAssertEqual(config, .default)
        XCTAssertEqual(config.requests.xpPer, 1)
        XCTAssertEqual(config.requests.dailyCap, 200)
        XCTAssertEqual(config.tokensPerSecond.xpPer10, 1)
        XCTAssertEqual(config.tokensPerSecond.capPerTurn, 20)
        XCTAssertEqual(config.confidence.floor, 0.25, accuracy: 0.0001)
        XCTAssertEqual(config.confidence.fullAt, 0.90, accuracy: 0.0001)
        XCTAssertEqual(config.tobUse.xpPerCommand, 2)
        XCTAssertEqual(config.tobUse.dailyCap, 0, "Leif, 2026-12-11: the shipped default is unlocked (no daily cap)")
        XCTAssertEqual(config.resolveName("qwen38"), "qwen4", "the shipped name map aliases Leif's legacy seat names")
        XCTAssertEqual(config.resolveName("flint"), "bonsai")
        XCTAssertEqual(config.resolveName("glm53"), "glm53")
    }

    func testEveryTableDrivesTheWeights() throws {
        let toml = """
        # operator tweaks
        [sources.requests]
        xp_per = 3
        daily_cap = 50

        [sources.tokens_per_second]
        xp_per_10 = 2
        cap_per_turn = 30

        [sources.confidence]
        floor = 0.1
        full_at = 0.8

        [sources.tob_use]
        xp_per_command = 4
        daily_cap = 10

        [names]
        qwen38 = "qwen4"
        flint = "bonsai"
        """
        let config = try XpSourcesConfig.parse(toml, path: "/tmp/xp.toml")
        XCTAssertEqual(config.requests, .init(xpPer: 3, dailyCap: 50))
        XCTAssertEqual(config.tokensPerSecond, .init(xpPer10: 2, capPerTurn: 30))
        XCTAssertEqual(config.confidence.floor, 0.1, accuracy: 0.0001)
        XCTAssertEqual(config.confidence.fullAt, 0.8, accuracy: 0.0001)
        XCTAssertEqual(config.tobUse, .init(xpPerCommand: 4, dailyCap: 10))
        XCTAssertEqual(config.resolveName("qwen38"), "qwen4")
        XCTAssertEqual(config.resolveName("flint"), "bonsai")
        XCTAssertEqual(config.resolveName("glm53"), "glm53", "an unmapped name passes through")

        // An explicit [names] table REPLACES the shipped map (an empty one
        // means today's names only), it never merges with it.
        let replaced = try XpSourcesConfig.parse("[names]\nfint = \"qwen4\"\n", path: "/tmp/xp.toml")
        XCTAssertEqual(replaced.resolveName("fint"), "qwen4")
        XCTAssertEqual(replaced.resolveName("flint"), "flint", "the shipped flint alias is gone once [names] is written")
        XCTAssertEqual(replaced.resolveName("qwen38"), "qwen38")

        // A file with no [names] table keeps the shipped map.
        let noNames = try XpSourcesConfig.parse("[sources.requests]\nxp_per = 2\n", path: "/tmp/xp.toml")
        XCTAssertEqual(noNames.resolveName("flint"), "bonsai")
    }

    func testUnknownSourceNameIsAPlainErrorNamingTheName() {
        do {
            _ = try XpSourcesConfig.parse("[sources.vibes]\nxp_per = 1\n", path: "/tmp/xp.toml")
            XCTFail("an unknown source must be refused")
        } catch let error as XpSourcesError {
            XCTAssertTrue(error.description.contains("[sources.vibes]"), error.description)
            XCTAssertTrue(error.description.contains("known sources: requests, tokens_per_second, confidence, tob_use"), error.description)
        } catch {
            XCTFail("expected XpSourcesError, got \(error)")
        }
    }

    func testUnknownKeyInsideAKnownTableIsAPlainError() {
        do {
            _ = try XpSourcesConfig.parse("[sources.requests]\nxp_per = 1\nmultiplier = 9\n", path: "/tmp/xp.toml")
            XCTFail("an unknown key must be refused")
        } catch let error as XpSourcesError {
            XCTAssertTrue(error.description.contains("multiplier"), error.description)
        } catch {
            XCTFail("expected XpSourcesError, got \(error)")
        }
    }

    func testBadConfidenceOrderingIsAPlainError() {
        do {
            _ = try XpSourcesConfig.parse("[sources.confidence]\nfloor = 0.95\nfull_at = 0.5\n", path: "/tmp/xp.toml")
            XCTFail("floor above full_at must be refused")
        } catch let error as XpSourcesError {
            XCTAssertTrue(error.description.contains("floor 0.95"), error.description)
        } catch {
            XCTFail("expected XpSourcesError, got \(error)")
        }
    }

    /// The confidence multiplier: floor at 0, full (1.0) at full_at, clamped
    /// both ends.
    func testConfidenceMultiplierRunsFromFloorToFull() throws {
        let config = try XpSourcesConfig.parse("[sources.confidence]\nfloor = 0.25\nfull_at = 0.9\n", path: "/tmp/xp.toml")
        XCTAssertEqual(config.confidenceMultiplier(forConfidence: 0), 0.25, accuracy: 0.0001, "a real attempt at confidence 0 pays the floor")
        XCTAssertEqual(config.confidenceMultiplier(forConfidence: 0.45), 0.25 + 0.75 * 0.5, accuracy: 0.0001, "halfway to full_at is halfway to full")
        XCTAssertEqual(config.confidenceMultiplier(forConfidence: 0.90), 1.0, accuracy: 0.0001, "full_at pays full")
        XCTAssertEqual(config.confidenceMultiplier(forConfidence: 1.0), 1.0, accuracy: 0.0001, "clamped at full")
        XCTAssertEqual(config.confidenceMultiplier(forConfidence: -3), 0.25, accuracy: 0.0001, "clamped at the floor")
    }

    // MARK: - confidence-scaled awards (REQ-core-38)

    private func event(_ seq: Int, kind: String, witnessed: Bool, confidence: Double?) -> EvidenceLedgerEvent {
        EvidenceLedgerEvent(
            seq: seq, ts: "2026-12-10T00:00:0\(seq)Z", actor: "flint", kind: kind,
            workItem: "w-\(seq)", claim: "claim", evidence: "evidence",
            witness: "tob/test", prevHash: "hash", witnessed: witnessed, confidence: confidence)
    }

    func testConfidenceZeroOnAWitnessedRealAttemptPaysTheFloor() {
        let value = EvidenceLedger.awardValue(forEvent: event(1, kind: "completion", witnessed: true, confidence: 0.0))
        XCTAssertEqual(value, 10, "the floor multiplier (0.25) scales the 40 completion award to 10")
        let review = EvidenceLedger.awardValue(forEvent: event(2, kind: "review_verdict", witnessed: true, confidence: 0.0))
        XCTAssertEqual(review, 4, "15 * 0.25 rounds to 4")
    }

    func testConfidenceAtFullAtPaysTheFullAward() {
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: event(1, kind: "completion", witnessed: true, confidence: 0.90)), 40, "confidence 0.90 (full_at) pays the full 40")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: event(2, kind: "review_verdict", witnessed: true, confidence: 1.0)), 15)
    }

    func testBareDonePaysZeroRegardlessOfConfidence() {
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: event(1, kind: "completion", witnessed: false, confidence: 0.0)), 0, "a bare done with no work pays 0 (confidence 0)")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: event(2, kind: "completion", witnessed: false, confidence: 0.95)), 0, "an unwitnessed row pays 0 even with high recorded confidence")
    }

    func testEventWithoutConfidenceKeepsTheFullAward() {
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: event(1, kind: "completion", witnessed: true, confidence: nil)), 40, "history is never repriced: no recorded confidence keeps the full award")
        // The line as written is byte-identical to the pre-change shape: the
        // nil confidence key is absent, so the hash-as-written is unchanged.
        let line = EvidenceLedger.line(of: event(1, kind: "completion", witnessed: true, confidence: nil))
        XCTAssertFalse(line.contains("confidence"), "a nil confidence row serializes without the key: \(line)")
    }

    func testRecordedConfidenceRoundTripsThroughTheLine() throws {
        let original = event(1, kind: "completion", witnessed: true, confidence: 0.9)
        let line = EvidenceLedger.line(of: original)
        XCTAssertTrue(line.contains("\"confidence\" : 0.9") || line.contains("\"confidence\":0.9") || line.contains("0.9"), line)
        let decoded = try JSONDecoder().decode(EvidenceLedgerEvent.self, from: Data(line.utf8))
        XCTAssertEqual(decoded.confidence, 0.9)
        // And the hash covers the line as written either way.
        XCTAssertEqual(EvidenceLedger.hash(of: decoded), EvidenceLedger.hash(ofLine: line))
    }

    // MARK: - requests attribution (REQ-core-38)

    private func model(_ id: String?, _ requests: Int?) -> OmlxUsageModel {
        OmlxUsageModel(modelId: id, requests: requests, promptTokens: nil, completionTokens: nil, cachedTokens: nil, prefillSeconds: nil, generationSeconds: nil, requestSeconds: nil, timedRequests: nil, totalTokens: nil, cacheEfficiency: nil, generationTps: nil, prefillTps: nil, averageRequestSeconds: nil)
    }

    func testAUniqueModelPaysItsSeat() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/GLM-5.3-Flash-oQ4e-mtp", 120)],
            members: [(key: "glm53", modelID: "omlx/GLM-5.3-Flash-oQ4e-mtp"), (key: "qwen4", modelID: "omlx/Qwen4-35B-A3B-oQ6e-mtp")],
            resolve: { $0 }
        )
        XCTAssertEqual(bySeat["glm53"]?.requests, 120)
        XCTAssertEqual(bySeat["glm53"]?.modelId, "omlx/GLM-5.3-Flash-oQ4e-mtp")
        // L4 semantics: every uniquely-owned seat gets an honest entry, even
        // one whose model drew no requests today (0, owned, not shared).
        XCTAssertEqual(bySeat["qwen4"]?.requests, 0)
        XCTAssertEqual(bySeat["qwen4"]?.shared, false)
        XCTAssertEqual(bySeat["qwen4"]?.modelId, "omlx/Qwen4-35B-A3B-oQ6e-mtp")
    }

    /// The shared-total rule: a model id claimed by two roster members (bonsai
    /// and bonsai-review on one model) pays NEITHER seat.
    func testSharedModelTotalPaysNoSeat() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/Bonsai-2.5-27B-mlx-2bit", 61)],
            members: [(key: "bonsai", modelID: "omlx/Bonsai-2.5-27B-mlx-2bit"), (key: "bonsai-review", modelID: "omlx/Bonsai-2.5-27B-mlx-2bit")],
            resolve: { $0 }
        )
        XCTAssertEqual(bySeat["bonsai"]?.shared, true, "a shared total marks its owners so the bar can say why they pay nothing")
        XCTAssertEqual(bySeat["bonsai-review"]?.shared, true)
        XCTAssertEqual(bySeat["bonsai"]?.requests, 0)
    }

    /// Round-1 review finding L4: a uniquely-owned seat that simply drew no
    /// requests today gets (0, owned, shared=false) — the bar says "drew no
    /// requests", NOT "a shared total pays nobody".
    func testOwnedModelWithNoUsageStillGetsAnHonestZero() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [],
            members: [(key: "glm53", modelID: "omlx/GLM-5.3-Flash-oQ4e-mtp"), (key: "qwen4", modelID: "omlx/Qwen4-35B-A3B-oQ6e-mtp")],
            resolve: { $0 }
        )
        XCTAssertEqual(bySeat["glm53"]?.requests, 0)
        XCTAssertEqual(bySeat["glm53"]?.shared, false)
        XCTAssertEqual(bySeat["qwen4"]?.requests, 0)
        XCTAssertEqual(bySeat["qwen4"]?.shared, false)
    }

    /// Round-3 review finding L5': a seat that owns model A outright AND is a
    /// member of shared model B keeps A's requests — the shared total pays
    /// nobody but never clobbers the seat's own evidence (order-independent).
    func testOwnedModelRequestsSurviveASharedModelMark() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/A", 120), model("omlx/B", 61)],
            members: [(key: "qwen4", modelID: "omlx/A"), (key: "qwen4", modelID: "omlx/B"), (key: "glm53", modelID: "omlx/B")],
            resolve: { $0 }
        )
        XCTAssertEqual(bySeat["qwen4"]?.requests, 120, "the owned model's requests survive the shared mark")
        XCTAssertEqual(bySeat["qwen4"]?.shared, true, "the seat participates in a shared total")
        XCTAssertEqual(bySeat["glm53"]?.shared, true)
        XCTAssertEqual(bySeat["glm53"]?.requests, 0)
    }

    /// corvid-agent round-7 nit: a live seat literally named like an alias key
    /// keeps its own model ownership — the [names] map pays only legacy names.
    func testLiveSeatRequestsResolverKeepsALiveSeatNamedLikeAnAliasKey() {
        let xp = XpSourcesConfig.default  // ships flint → bonsai
        let resolve = AgentStatus.requestsResolver(renderedIds: ["flint", "bonsai"], xp: xp)
        XCTAssertEqual(resolve("flint"), "flint", "a live seat named flint reads as itself, map or no map")
        XCTAssertEqual(resolve("qwen38"), "qwen4", "a legacy name still aliases")
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/Bonsai-2.5-27B-mlx-2bit", 61)],
            members: [(key: "flint", modelID: "omlx/Bonsai-2.5-27B-mlx-2bit"), (key: "bonsai", modelID: "omlx/Bonsai-2.5-27B-mlx-2bit")],
            resolve: resolve
        )
        // Both keys are live ids here, so the model has two owners — a shared
        // total pays nobody. The point of the pin: flint is NOT silently
        // merged into bonsai (which would leave ONE owner and pay bonsai).
        XCTAssertEqual(bySeat["flint"]?.shared, true)
        XCTAssertEqual(bySeat["bonsai"]?.shared, true)
    }

    func testNameMapAppliesToModelOwners() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/Legacy-27B", 9)],
            members: [(key: "flint", modelID: "omlx/Legacy-27B")],
            resolve: { $0 == "flint" ? "bonsai" : $0 }
        )
        XCTAssertEqual(bySeat["bonsai"]?.requests, 9, "the owner resolves through the name map")
        XCTAssertTrue(bySeat["flint"] == nil)
    }

    // MARK: - tokens-per-second honesty (REQ-core-38)

    func testSeatOwnsMatchesExactAndSuffixedNamesOnly() {
        XCTAssertTrue(AgentStatus.seatOwns("qwen4", characterId: "qwen4", resolve: { $0 }))
        XCTAssertTrue(AgentStatus.seatOwns("tob-qwen4", characterId: "qwen4", resolve: { $0 }))
        XCTAssertTrue(AgentStatus.seatOwns("legacy_qwen4", characterId: "qwen4", resolve: { $0 }))
        XCTAssertFalse(AgentStatus.seatOwns("qwen4-review", characterId: "qwen4", resolve: { $0 }), "a reviewer seat that contains the id must never pay it")
        XCTAssertFalse(AgentStatus.seatOwns("grok", characterId: "qwen4", resolve: { $0 }))
    }

    /// The runtime sources: an own-session rate pays floor(rate/10)*xp_per_10
    /// capped at cap_per_turn; a borrowed rate (nil) pays nothing — nil is nil,
    /// not a zero invented.
    func testRuntimeSourcesPayOwnRatesOnly() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-runtime-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let env = ["TOB_CONFIG_HOME": home.path]
        let qwen = Character(id: "qwen4", displayName: "Qwen4", glyph: "🌙", modelId: "omlx/Qwen4-35B-A3B-oQ6e-mtp", seat: "qwen4")

        // An own terminal at 32 tok/s pays 3 xp (floor(32/10) * 1).
        let own = [PartySeat(name: "tob-qwen4", backend: "herdr", state: "busy", tokPerSecond: 32.0)]
        let runtime = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: own, ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(runtime.xp, 3, "floor(32/10) * xp_per_10 = 3: \(runtime.bars)")
        let tps = runtime.bars.first { $0.name == "tokens_per_second" }
        XCTAssertEqual(tps?.xp, 3)
        XCTAssertTrue(tps?.detail.contains("32.0 tok/s") == true, tps?.detail ?? "")
        XCTAssertTrue(tps?.detail.contains("own session rate") == true, "the bar names where the number came from")

        // A borrowed rate (nil tok/s) pays nothing and says so honestly.
        let borrowed = [PartySeat(name: "tob-qwen4", backend: "herdr", state: "busy", tokPerSecond: nil)]
        let nilRuntime = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: borrowed, ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(nilRuntime.xp, 0, "a borrowed rate pays nothing")
        let nilBar = nilRuntime.bars.first { $0.name == "tokens_per_second" }
        XCTAssertTrue(nilBar?.detail.contains("pays nothing") == true, nilBar?.detail ?? "")

        // A rate that does not name this seat pays nothing.
        let other = [PartySeat(name: "tob-grok", backend: "herdr", state: "busy", tokPerSecond: 90.0)]
        let otherRuntime = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: other, ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(otherRuntime.xp, 0, "another seat's rate is not this seat's evidence")

        // The cap: 400 tok/s would pay 40; cap_per_turn is 20.
        let fast = [PartySeat(name: "qwen4", backend: "rune", state: "busy", tokPerSecond: 400.0)]
        let capped = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: fast, ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(capped.xp, 20, "cap_per_turn caps the tok/s source")
        XCTAssertTrue(capped.bars.first { $0.name == "tokens_per_second" }?.detail.contains("capped") == true)
    }

    /// Requests pay min(n, daily_cap) * xp_per; an unreachable oMLX degrades
    /// honestly (the bar says so), never a fabricated zero.
    func testRuntimeRequestsBarHonorsTheCapAndHonestDegradation() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-requests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let env = ["TOB_CONFIG_HOME": home.path]
        let glm = Character(id: "glm53", displayName: "GLM", glyph: "🧭", modelId: "omlx/GLM-5.3-Flash-oQ4e-mtp", seat: "glm53")

        let paid = try await AgentStatus.runtimeSources(character: glm, requests: (requests: 120, modelId: "omlx/GLM", shared: false), requestsNote: nil, partySeats: [], ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(paid.xp, 120, "120 requests under the 200 daily cap pay 120 * xp_per")
        XCTAssertTrue(paid.bars.first { $0.name == "requests" }?.detail.contains("120 requests") == true)

        let capped = try await AgentStatus.runtimeSources(character: glm, requests: (requests: 500, modelId: "omlx/GLM", shared: false), requestsNote: nil, partySeats: [], ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(capped.xp, 200, "the daily cap pays at most 200 * xp_per")

        let down = try await AgentStatus.runtimeSources(character: glm, requests: nil, requestsNote: "oMLX usage unavailable", partySeats: [], ledgerEvents: [], ledgerPath: nil, env: env)
        XCTAssertEqual(down.xp, 0)
        let bar = down.bars.first { $0.name == "requests" }
        XCTAssertTrue(bar?.detail.contains("requests unknown, 0 paid") == true, bar?.detail ?? "", )
        XCTAssertFalse(bar?.detail.contains("0 requests today") == true, "the bar must not invent a zero count")
    }

    /// The tob-use bar counts today's witnessed usage rows through the name
    /// map; the confidence bar names the multipliers it applied.
    func testRuntimeTobUseAndConfidenceBarsReadTheLedgerThroughTheNameMap() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-ledger-bars-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let env = ["TOB_CONFIG_HOME": home.path]
        let qwen = Character(id: "qwen4", displayName: "Qwen4", glyph: "🌙", modelId: "omlx/Qwen4-35B-A3B-oQ6e-mtp", seat: "qwen4")
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        let events = [
            EvidenceLedgerEvent(seq: 1, ts: "\(day)T10:00:00Z", actor: "qwen38", kind: "usage", workItem: "usage:quest-log:q-1", claim: "correct tob usage", evidence: "usage:quest-log:q-1", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
            EvidenceLedgerEvent(seq: 2, ts: "\(day)T11:00:00Z", actor: "qwen4", kind: "completion", workItem: "w-2", claim: "shipped", evidence: "w-2", witness: "tob/0.6.0", prevHash: "h", witnessed: true, confidence: 0.90),
        ]
        let runtime = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: [], ledgerEvents: events, ledgerPath: "/ledger/events.jsonl", env: env)
        let tobUse = runtime.bars.first { $0.name == "tob_use" }
        XCTAssertEqual(tobUse?.xp, 2, "the qwen38 usage row pays qwen4 through the name map (2 xp)")
        XCTAssertTrue(tobUse?.detail.contains("1 distinct commands paid") == true, tobUse?.detail ?? "")
        XCTAssertTrue(tobUse?.detail.contains("1 rows today") == true && tobUse?.detail.contains("no daily cap") == true, tobUse?.detail ?? "")
        let confidence = runtime.bars.first { $0.name == "confidence" }
        XCTAssertTrue(confidence?.detail.contains("×1.00") == true, confidence?.detail ?? "")
        XCTAssertTrue(confidence?.detail.contains("already in the evidence total") == true, "the confidence bar never double-counts")
        XCTAssertEqual(runtime.xp, 0, "the ledger-sourced bars add nothing to the runtime xp")
    }

    /// Round-1 review finding L5: awards dedup on (beneficiary, kind, work
    /// item) for life, so the tob-use bar counts DISTINCT witnessed work
    /// items ever — a duplicate row today or a repeat of the same work item
    /// on a later day adds nothing, and the bar says so.
    func testTobUseBarDeduplicatesByWorkItemForLife() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-tobuse-dedup-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let env = ["TOB_CONFIG_HOME": home.path]
        let qwen = Character(id: "qwen4", displayName: "Qwen4", glyph: "🌙", modelId: "omlx/Qwen4-35B-A3B-oQ6e-mtp", seat: "qwen4")
        let today = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        let events = [
            EvidenceLedgerEvent(seq: 1, ts: "\(today)T10:00:00Z", actor: "qwen4", kind: "usage", workItem: "usage:quest-log:q-1", claim: "correct tob usage", evidence: "usage:quest-log:q-1", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
            EvidenceLedgerEvent(seq: 2, ts: "\(today)T11:00:00Z", actor: "qwen4", kind: "usage", workItem: "usage:quest-log:q-1", claim: "correct tob usage", evidence: "usage:quest-log:q-1", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
            EvidenceLedgerEvent(seq: 3, ts: "\(today)T12:00:00Z", actor: "qwen4", kind: "usage", workItem: "usage:quest-log:q-2", claim: "correct tob usage", evidence: "usage:quest-log:q-2", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
        ]
        let runtime = try await AgentStatus.runtimeSources(character: qwen, requests: nil, requestsNote: nil, partySeats: [], ledgerEvents: events, ledgerPath: "/ledger/events.jsonl", env: env)
        let tobUse = runtime.bars.first { $0.name == "tob_use" }
        XCTAssertEqual(tobUse?.xp, 4, "2 distinct work items at 2 xp each — the duplicate pays nothing")
        XCTAssertTrue(tobUse?.detail.contains("2 distinct commands paid") == true, tobUse?.detail ?? "")
        XCTAssertTrue(tobUse?.detail.contains("3 rows today") == true, "the raw row count is named honestly in the detail: \(tobUse?.detail ?? "")")
    }

    /// Round-2 review finding M3: the shipped [names] map must never steal a
    /// LIVE seat's own history. With both flint and bonsai rostered, flint's
    /// own scorecard rows and ledger rows stay flint's — the map pays legacy
    /// names only.
    func testLiveSeatIsNeverStolenByTheNameMap() async throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "🌱", modelId: "omlx/Bonsai-2.5-27B-mlx-2bit", seat: "flint")
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        let flintRows = [ScorecardRow(ts: "\(day)T10:00:00Z", role: "worker", task: "flint-own-task", minutes: 10)]
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: flintRows.count)
        let config = CharacterConfig.default
        let xp = XpSourcesConfig.default  // ships flint → bonsai
        let events = [
            EvidenceLedgerEvent(seq: 1, ts: "\(day)T10:00:00Z", actor: "flint", kind: "completion", workItem: "flint-own-task", claim: "done", evidence: "flint-own-task", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
            EvidenceLedgerEvent(seq: 2, ts: "\(day)T11:00:00Z", actor: "flint", kind: "usage", workItem: "usage:quest-log:q-1", claim: "correct tob usage", evidence: "usage:quest-log:q-1", witness: "tob/0.6.0", prevHash: "h", witnessed: true),
        ]
        // With flint declared live, flint's own rows pay FLINT.
        let state = CharacterCompute.state(character: flint, rows: flintRows, source: source, config: config, ledgerEvents: events, xpSources: xp, liveSeats: ["flint", "bonsai"])
        XCTAssertTrue(state.xp >= config.completionAward, "a live seat's own evidence pays itself: \(state.xp)")
        XCTAssertTrue(state.tasksCompletedProvenance.contains { $0.contains("flint-own-task") })
        // Without the live-seat guard (the old behavior), the same rows would
        // have been paid to bonsai and flint would show 0.
        // The BARS agree with the evidence total (round-3 finding L3'): the
        // confidence and tob-use views resolve flint's rows to flint, so the
        // panel never contradicts itself under a colliding roster.
        let runtime = try await AgentStatus.runtimeSources(character: flint, requests: nil, requestsNote: nil, partySeats: [], ledgerEvents: events, ledgerPath: "/ledger/events.jsonl", env: ["TOB_CONFIG_HOME": FileManager.default.temporaryDirectory.path], xp: xp, liveSeats: ["flint", "bonsai"])
        let tobUse = runtime.bars.first { $0.name == "tob_use" }
        XCTAssertEqual(tobUse?.xp, 2, "the tob-use bar pays flint's own usage row to flint")
        let confidence = runtime.bars.first { $0.name == "confidence" }
        XCTAssertEqual(confidence?.xp, 0)
        XCTAssertTrue(confidence?.detail.contains("no recorded confidence") == true, "flint's completion row is not another seat's confidence view: \(confidence?.detail ?? "")")
    }

    /// Round-2 review finding L2: two roster entries resolving to the SAME
    /// seat (qwen38 and qwen4 both rostered on one model) are ONE owner — the
    /// model pays that seat, it is not a shared total.
    func testDuplicateRosterKeysResolvingToOneSeatAreOneOwner() {
        let bySeat = AgentStatus.requestsBySeat(
            usageModels: [model("omlx/Qwen4-35B-A3B-oQ6e-mtp", 61)],
            members: [(key: "qwen38", modelID: "omlx/Qwen4-35B-A3B-oQ6e-mtp"), (key: "qwen4", modelID: "omlx/Qwen4-35B-A3B-oQ6e-mtp")],
            resolve: { $0 == "qwen38" ? "qwen4" : $0 }
        )
        XCTAssertEqual(bySeat["qwen4"]?.requests, 61, "one resolved seat owns the model outright")
        XCTAssertEqual(bySeat["qwen4"]?.shared, false)
    }

    /// Round-1 review finding B2: when a seat has BOTH its own scorecard file
    /// and an alias file (e.g. flint-scores.jsonl paying bonsai), every
    /// group's rows count — groups.first would drop the alias history.
    func testAliasFileRowsSurviveAlongsideTheSeatOwnFile() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("xp-b2-merge-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let own = home.appendingPathComponent("bonsai-scores.jsonl")
        let alias = home.appendingPathComponent("flint-scores.jsonl")
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        try Data("{\"day\":\"\(day)\",\"task\":\"own-file-task\",\"minutes\":10}\n".utf8).write(to: own)
        try Data("{\"day\":\"\(day)\",\"task\":\"alias-file-task\",\"minutes\":85}\n".utf8).write(to: alias)
        let config = XpSourcesConfig(names: ["flint": "bonsai"])
        let groups = [
            CharacterScorecardGroup(characterId: "bonsai", scorecardPath: own.path, rows: try CharacterEvidence.loadScorecardRows(from: own)),
            CharacterScorecardGroup(characterId: "bonsai", scorecardPath: alias.path, rows: try CharacterEvidence.loadScorecardRows(from: alias)),
        ]
        let rows = AgentStatus.rows(for: "bonsai", groups: groups)
        XCTAssertEqual(rows.map { $0.task }, ["own-file-task", "alias-file-task"], "the seat's own file AND the alias file both pay")
    }

    // MARK: - the usage award and cap come from xp.toml (REQ-core-41)

    func testUsageAwardAndCapComeFromXpToml() throws {
        let config = try XpSourcesConfig.parse("[sources.tob_use]\nxp_per_command = 5\ndaily_cap = 3\n", path: "/tmp/xp.toml")
        // The read path values a witnessed usage row at the configured award.
        let paid = event(1, kind: "usage", witnessed: true, confidence: nil)
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: paid, xp: config), 5, "xp_per_command drives the read-time value")
        // The write path honors the configured cap: row 4 is the capped row.
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("xp-usage-cap-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let ledger = EvidenceLedger(env: root.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        for index in 1...3 {
            let outcome = try ledger.recordUsageOnce(actor: "flint", workItem: "usage:quest-log:q-\(index)", day: day, dailyCap: config.tobUse.dailyCap)
            XCTAssertEqual(outcome, .paid)
        }
        let outcome = try ledger.recordUsageOnce(actor: "flint", workItem: "usage:quest-log:q-4", day: day, dailyCap: config.tobUse.dailyCap)
        XCTAssertEqual(outcome, .capped, "the configured daily_cap caps the paid rows")
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 4)
        XCTAssertEqual(events.filter { $0.witnessed }.count, 3)
        XCTAssertEqual(events.last?.claim, "capped", "the capped row is the honest 0-XP row")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: events.last!, xp: config), 0)
        // The binary default stays the shipped default.
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: paid), 2, "without xp.toml the usage award is the binary default 2")
    }
}
