import XCTest
@testable import TobKit

final class AgentSampleTests: XCTestCase {
    // MARK: - Recorded fixture status lines

    /// Real `hc read` status lines, copied from the recorded corpus (the 2026-11-26
    /// live sweep and the vault note `2026-11-24-omlx-agent-telemetry-and-throughput.md`).
    /// Tests never run live `hc` and never grep the filesystem for samples.
    static let workingLine = "working 16m 0s · ~15 tok/s   [7.1% · 19k/262k]"
    static let idleLine = "idle · ~0 tok/s"
    static let flintLine = "flint 40B (oMLX, oQ4e, 256k) 129k (U 15k + R 115k) | 3.4k | 96.5% GPU"

    // MARK: - tok/s from a recorded status line

    func testTokPerSecondFromRecordedWorkingLine() {
        XCTAssertEqual(AgentSampleParser.tokPerSecond(fromStatusLine: AgentSampleTests.workingLine), 15)
    }

    func testTokPerSecondFromRecordedIdleLine() {
        XCTAssertEqual(AgentSampleParser.tokPerSecond(fromStatusLine: AgentSampleTests.idleLine), 0)
    }

    /// Review finding 3 (party-status review wave): the k multiplier is part
    /// of the figure — 19k is 19000 tokens, not 19.
    func testContextTokensAppliesTheKMultiplier() {
        XCTAssertEqual(AgentSampleParser.contextTokens(fromStatusLine: AgentSampleTests.workingLine), 19000)
        XCTAssertEqual(AgentSampleParser.contextTokens(fromStatusLine: "working 3m · [5.0% · 700/262k]"), 700)
    }

    /// Review finding 2 (party-status review wave): a "~N" that is NOT a
    /// generation rate — "retry in ~2m" — must yield nil, not 2 tok/s.
    func testTokPerSecondAnchorsOnTheUnit() {
        XCTAssertNil(AgentSampleParser.tokPerSecond(fromStatusLine: "working 3m · retry in ~2m"),
            "a bare ~N with no tok/s unit is not a generation rate")
        XCTAssertEqual(AgentSampleParser.tokPerSecond(fromStatusLine: "working 16m 0s · ~15 tok/s"), 15)
    }

    /// An agent/model-first recorded line (`flint 40B … | 3.4k | 96.5% GPU`) carries no
    /// `~N tok/s` figure, so the honest scrape yields nil rather than guessing.
    func testTokPerSecondFromRecordedFlintLineIsNil() {
        XCTAssertNil(AgentSampleParser.tokPerSecond(fromStatusLine: AgentSampleTests.flintLine))
    }

    // MARK: - Typed scrape of a recorded status line

    func testAgentSampleScrapesRecordedWorkingLine() {
        let sample = AgentSampleParser.agentSample(
            fromStatusLine: AgentSampleTests.workingLine,
            terminal: "t9",
            name: "flint",
            template: "flint-worker",
            model: "flint-oQ4e"
        )
        XCTAssertEqual(sample?.terminal, "t9")
        XCTAssertEqual(sample?.name, "flint")
        XCTAssertEqual(sample?.template, "flint-worker")
        XCTAssertEqual(sample?.model, "flint-oQ4e")
        XCTAssertEqual(sample?.status, "working")
        XCTAssertEqual(sample?.tokPerSecond, 15)
        XCTAssertEqual(sample?.contextPercent, 7.1)
        XCTAssertEqual(sample?.tokens, 19000, "19k is 19000 tokens (the k multiplier is part of the figure)")
        XCTAssertNil(sample?.gpuPercent)
    }

    func testAgentSampleScrapesRecordedIdleLine() {
        let sample = AgentSampleParser.agentSample(
            fromStatusLine: AgentSampleTests.idleLine,
            terminal: "t10",
            name: "qwen38"
        )
        XCTAssertEqual(sample?.terminal, "t10")
        XCTAssertEqual(sample?.name, "qwen38")
        XCTAssertEqual(sample?.status, "idle")
        XCTAssertEqual(sample?.tokPerSecond, 0)
        XCTAssertNil(sample?.contextPercent)
        XCTAssertNil(sample?.gpuPercent)
    }

    func testAgentSampleScrapesRecordedFlintLine() {
        let sample = AgentSampleParser.agentSample(
            fromStatusLine: AgentSampleTests.flintLine,
            terminal: "t11",
            name: "flint",
            template: "flint-worker",
            model: "flint-oQ4e"
        )
        XCTAssertEqual(sample?.terminal, "t11")
        XCTAssertEqual(sample?.name, "flint")
        XCTAssertEqual(sample?.gpuPercent, 96.5)
        XCTAssertNil(sample?.status)
        XCTAssertNil(sample?.tokPerSecond)
    }

    /// The old artifact: a working line whose generation tok/s figure sat beside a
    /// context-meter reading (2917 tokens in use) that an untyped read could pick up as
    /// the rate. The typed parse reads the generation tok/s after `~` and the context
    /// meter separately, so the honest figure (~30) survives and the context token count
    /// rides along untouched instead of being scraped as the generation rate.
    func testAgentSampleParsesTheOldArtifactLineHonestly() {
        let oldArtifactLine = "working 12m 0s · ~30 tok/s   [11.1% · 2917/262k]"
        let sample = AgentSampleParser.agentSample(
            fromStatusLine: oldArtifactLine,
            terminal: "t13",
            name: "flint",
            template: "flint-worker",
            model: "flint-oQ4e"
        )
        XCTAssertEqual(sample?.status, "working")
        XCTAssertEqual(sample?.tokPerSecond, 30, "the generation tok/s is the `~N` figure, not the context token count")
        XCTAssertEqual(sample?.contextPercent, 11.1)
        XCTAssertEqual(sample?.tokens, 2917)
    }

    /// A line the sampler does not scrape honestly yields nil, never a guess.
    func testAgentSampleReturnsNilForUnscrapeableLine() {
        XCTAssertNil(AgentSampleParser.agentSample(fromStatusLine: "nothing to see here", terminal: "t12", name: "glm"))
    }

    // MARK: - The sampler as it is really called (fake take, no live hc)

    /// The seat identity (terminal, name, template, model) comes from the `hc ls` entry;
    /// the activity state, tok/s and context meter come from the `hc read` status line.
    func testAgentSamplerParsesFixtureLinesThroughFakeTake() async throws {
        let listingJSON = """
        { "terminals": [ { "address": "t9", "name": "flint", "state": "live", "status": "working", "template": "flint-worker", "model": "flint-oQ4e" } ] }
        """
        let take: @Sendable ([String]) throws -> Shell.Result = { arguments in
            if arguments == ["ls"] {
                return Shell.Result(exitCode: 0, standardOutput: listingJSON, standardError: "")
            }
            return Shell.Result(exitCode: 0, standardOutput: AgentSampleTests.workingLine, standardError: "")
        }
        let sampler = AgentSampler(take: take)
        let samples = try await sampler.liveSamples()
        XCTAssertEqual(samples.count, 1)
        XCTAssertEqual(samples[0].terminal, "t9")
        XCTAssertEqual(samples[0].name, "flint")
        XCTAssertEqual(samples[0].status, "working")
        XCTAssertEqual(samples[0].tokPerSecond, 15)
    }
}
