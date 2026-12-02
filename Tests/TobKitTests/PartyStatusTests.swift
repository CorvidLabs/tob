import Foundation
import XCTest
@testable import tob
@testable import TobKit

/// party-status Stage B: the party status panel — the one-screen box-drawing
/// render of a named party from a fake pinned party file + fake live samples,
/// the same golden-panel discipline the character panel tests use.
final class PartyStatusTests: XCTestCase {

    // MARK: - fixtures

    /// A fake pinned party file: the `three` formation (orchestrator +
    /// primary-reviewer + worker) with its cast-time seat bindings.
    private func mainThreeFile() -> PartyFile {
        PartyFile(
            name: "main-three",
            seats: [
                PartySeatAssignment(role: "orchestrator", character: "corvid-lead", seat: "orchestrator", bindingDigest: "digest-a"),
                PartySeatAssignment(role: "primary-reviewer", character: "qwen", seat: "qwen", bindingDigest: "digest-b"),
                PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "digest-c"),
            ]
        )
    }

    /// The fake live samples the orchestrator seat and the worker seat read off
    /// their terminals; the primary-reviewer seat has no terminal (idle).
    private func mainThreeSamples() -> [AgentSample] {
        [
            AgentSample(terminal: "orchestrator", name: "corvid-lead", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", tokPerSecond: 12.4, status: "working"),
            AgentSample(terminal: "flint", name: "flint", template: "flint-worker", model: "omlx/flint-oQ4e", tokPerSecond: 53.0, status: "working"),
        ]
    }

    // MARK: - rendering

    func testRenderPartyStatusGoldenPanelFromFakePartyFileAndSamples() {
        let file = mainThreeFile()
        let samples = mainThreeSamples()
        let assembled = partyStatus(file: file, samples: samples)
        let status = PartyStatus(
            partyId: assembled.partyId,
            seats: assembled.seats,
            combinedGenerationTps: assembled.combinedGenerationTps,
            questId: "q-12",
            characters: [PartyCharacterLine(name: "flint", level: 0, xp: 85, xpNext: 100)]
        )

        let rendered = renderPartyStatus(status)
        let expected = """
        party status: main-three
        ├─ seats   orchestrator corvid-lead working 12.40 tok/s
        │          primary-reviewer qwen idle
        │          worker flint working 53.00 tok/s
        ├─ xp      FLINT Lv 0 · 85/100 xp
        ├─ dps     party DPS: 65.40 tok/s combined generation across 2 live seat(s)
        └─ quest   q-12
        """
        XCTAssertEqual(rendered, expected, "the golden party status panel (design docs/DESIGN-party-layer.md §9.2)")
    }

    /// A seat whose terminal never appeared is idle — honestly, never guessed.
    func testRenderPartyStatusMissingTerminalIsIdleNotGuessed() {
        let file = PartyFile(name: "solo", seats: [PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "digest-a")])
        let status = partyStatus(file: file, samples: [])

        XCTAssertEqual(status.seats.count, 1)
        XCTAssertNil(status.seats[0].state, "the seat row carries the honest nil until a sample lands")
        XCTAssertTrue(renderPartyStatus(status).contains("worker flint idle"), "a missing terminal renders idle, never guessed")
        // Review finding 1 (party-status review wave): a LIVE seat whose sample
        // is GPU-only (state nil, gpuPercent set) assembles as "unknown" —
        // the session exists, the activity is unscrapable — never a false idle.
        let gpuOnlyLine = "flint 40B (oMLX, oQ4e, 256k) 129k (U 15k + R 115k) | 3.4k | 96.5% GPU"
        let gpuSample = AgentSampleParser.agentSample(fromStatusLine: gpuOnlyLine, terminal: "flint", name: "flint")
        let live = partyStatusSeats(for: PartyFile(name: "solo", seats: [PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "d")]), samples: [gpuSample].compactMap { $0 })
        XCTAssertEqual(live[0].state, "unknown", "a live GPU-only seat is unknown, not idle: got \(live[0].state)")
        XCTAssertEqual(renderPartyStatus(status).split(separator: "\n").first, "party status: solo")
        XCTAssertTrue(renderPartyStatus(status).contains("worker flint idle"), "a missing terminal renders idle, never guessed: \(renderPartyStatus(status))")
    }

    /// The party DPS total is the sum of the party's live seats, per seat.
    func testPartyStatusCombinesThePartiesLiveSeats() {
        let file = mainThreeFile()
        let samples = mainThreeSamples()
        let status = partyStatus(file: file, samples: samples)

        XCTAssertEqual(status.partyId, "main-three")
        XCTAssertEqual(status.seats.count, 3)
        XCTAssertEqual(status.combinedGenerationTps, 65.4, "12.4 tok/s orchestrator + 53.0 tok/s worker, the idle reviewer contributing nothing")
    }

    // MARK: - json

    func testRenderPartyStatusJSONCarriesThePanelData() throws {
        let status = PartyStatus(
            partyId: "main-three",
            seats: [
                PartyStatusSeat(role: "worker", character: "flint", seat: "flint", state: "working", model: "omlx/flint-oQ4e", tokPerSecond: 53.0),
            ],
            combinedGenerationTps: 53.0,
            questId: "q-12",
            characters: [PartyCharacterLine(name: "flint", level: 0, xp: 85, xpNext: 100)]
        )
        let json = try renderPartyStatusJSON(status)
        XCTAssertTrue(json.contains("\"partyId\""), "the json keeps the party id: \(json)")
        XCTAssertTrue(json.contains("\"combinedGenerationTps\""), "the json keeps the combined generation tok/s: \(json)")
        XCTAssertTrue(json.contains("\"questId\""), "the json keeps the quest: \(json)")
        XCTAssertTrue(json.contains("\"characters\""), "the json keeps the members: \(json)")
    }

    // MARK: - the command helper the panel rides on

    /// The moved command-side assembly (the party status for one pinned party
    /// from a fake party file + fake samples) renders the same panel the pure
    /// render produces — driven through the command helper, with fakes.
    func testPartyStatusCommandAssemblesThePanelFromFakePartyFileAndSamples() {
        let file = PartyFile(name: "solo", seats: [PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "digest-a")])
        let samples = [AgentSample(terminal: "flint", name: "flint", template: "flint-worker", model: "omlx/flint-oQ4e", tokPerSecond: 53.0, status: "working")]
        let status = PartyStatusCommand.partyStatus(
            file: file,
            samples: samples,
            roster: [],
            groups: [],
            ledgerEvents: [],
            ledgerVerified: false,
            ledgerURL: URL(fileURLWithPath: "/tmp/tob-ledger-test.jsonl"),
            config: .default,
            questRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-party-status-quests-\(UUID().uuidString)", isDirectory: true)
        )
        let rendered = renderPartyStatus(status)
        let expected = """
        party status: solo
        ├─ seats   worker flint working 53.00 tok/s
        ├─ xp      FLINT Lv 0 · 0/100 xp
        ├─ dps     party DPS: 53.00 tok/s combined generation across 1 live seat(s)
        └─ quest   none
        """
        XCTAssertEqual(rendered, expected, "the command helper renders the one-screen panel from the fake party file + samples")
    }
}
