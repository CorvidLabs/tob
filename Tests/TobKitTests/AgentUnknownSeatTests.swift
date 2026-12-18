import XCTest
@testable import tob

/// The unknown-seat refusal (Grok dogfood round 3 minor 2): `tob agent <name>`
/// with a name that is neither a driving verb nor a known seat refuses with a
/// plain message naming the seat and the known seats — never a silent roster.
final class AgentUnknownSeatTests: XCTestCase {
    private let roster = ["bonsai", "bonsai-review", "glm53", "grok", "qwen4", "rune-smoke", "weekly-facts"]

    func testUnknownSeatNamesItselfAndListsTheKnownSeats() {
        let refusal = Agent.unknownSeatRefusal(seatName: "flint", rosterIDs: roster)
        XCTAssertNotNil(refusal, "a retired seat name must refuse, not render the roster")
        XCTAssertTrue(refusal!.contains("unknown seat 'flint'"), "the refusal names the unknown seat")
        XCTAssertTrue(refusal!.contains("known seats: "), "the refusal lists the known seats")
        XCTAssertTrue(refusal!.contains("qwen4"), "the known-seat list is real")
    }

    func testDrivingVerbsAndBareFormsStillRenderTheRoster() {
        XCTAssertNil(Agent.unknownSeatRefusal(seatName: nil, rosterIDs: roster), "bare `tob agent` renders the roster")
        // q-14-2: the observation/control verbs join the driving-verb set —
        // verb-led, they still render the roster, never an unknown-seat refusal.
        for verb in ["status", "send", "stop", "do", "read", "wait", "interrupt", "rm"] {
            XCTAssertNil(Agent.unknownSeatRefusal(seatName: verb, rosterIDs: roster), "verb-led roster form '\(verb)' is unchanged")
        }
    }

    func testAKnownSeatDoesNotRefuse() {
        XCTAssertNil(Agent.unknownSeatRefusal(seatName: "qwen4", rosterIDs: roster), "a known seat is served, not refused")
    }
}
