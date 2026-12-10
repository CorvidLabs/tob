import XCTest
@testable import TobKit
@testable import tob

final class AgentsLiveTests: XCTestCase {
    // FR-2: the cap comes from [agents] max_live; unset = no cap; garbage is refused.
    func testCapReadsTheAgentsTable() throws {
        XCTAssertEqual(try AgentsLive.maxLive(tables: ["agents": ["max_live": "4"]]), 4)
        XCTAssertNil(try AgentsLive.maxLive(tables: ["agents": ["max_live": ""]]))
        XCTAssertNil(try AgentsLive.maxLive(tables: ["agents": [:]]))
        XCTAssertNil(try AgentsLive.maxLive(tables: [:]))
        XCTAssertThrowsError(try AgentsLive.maxLive(tables: ["agents": ["max_live": "lots"]])) { error in
            guard case SeatsError.invalidAgentsCap(let raw) = error else { return XCTFail("wrong error: \(error)") }
            XCTAssertEqual(raw, "lots")
        }
    }

    // FR-2: the refusal names the cap, the count and the live holders.
    func testCapRefusalNamesCapCountAndHolders() {
        let live = AgentsLive(
            rune: AgentsLiveSource(available: true, agents: [
                AgentsLiveAgent(name: "q-7-2", state: "working", source: "daemon-rune"),
            ]),
            herdr: AgentsLiveSource(available: true, agents: [
                AgentsLiveAgent(name: "t1st", state: "live", source: "herdr"),
            ])
        )
        let refusal = AgentsLive.capRefusal(cap: 2, live: live)
        XCTAssertTrue(refusal.contains("2 of 2"), refusal)
        XCTAssertTrue(refusal.contains("q-7-2 (daemon-rune)"), refusal)
        XCTAssertTrue(refusal.contains("t1st (herdr)"), refusal)
        XCTAssertTrue(refusal.contains("max_live"), refusal)
    }

    // FR-1: headroom is per the cap; no cap = nil.
    func testHeadroomFollowsTheCap() {
        let live = AgentsLive(
            rune: AgentsLiveSource(available: true, agents: [.init(name: "a", state: "working", source: "daemon-rune")]),
            herdr: AgentsLiveSource(available: true, agents: [.init(name: "b", state: "idle", source: "herdr")])
        )
        XCTAssertEqual(live.headroom(cap: 4), 2)
        XCTAssertEqual(live.headroom(cap: 2), 0)
        XCTAssertNil(live.headroom(cap: nil))
        XCTAssertEqual(live.count, 2)
    }

    // FR-1: degradation is per-source and honest — each unavailable source
    // names its reason, and the other source's rows still render.
    func testReportDegradesPerSourceAndNeverHidesAFailure() {
        let live = AgentsLive(
            rune: AgentsLiveSource(available: false, reason: "the tob daemon is not serving /tmp/x (start it with: tob daemon run)"),
            herdr: AgentsLiveSource(available: true, agents: [.init(name: "t14z", state: "live", source: "herdr")])
        )
        let text = live.report(cap: 5)
        XCTAssertTrue(text.contains("● t14z — live (herdr)"), text)
        XCTAssertTrue(text.contains("daemon-rune: the tob daemon is not serving"), text)
        XCTAssertTrue(text.contains("cap 5, live 1, headroom 4"), text)
        let uncapped = AgentsLive(rune: AgentsLiveSource(available: true), herdr: AgentsLiveSource(available: true)).report(cap: nil)
        XCTAssertTrue(uncapped.contains("no cap set"), uncapped)
    }

    // FR-1 real paths: a daemon socket that does not exist is unavailable with
    // the plain reason, and hc pointing at a nonexistent binary is too —
    // independently, never a throw, never a hang.
    func testGatherDegradesWhenBothSourcesAreAbsent() {
        let missing = URL(fileURLWithPath: "/tmp/tob-agents-live-no-such-socket-\(UUID().uuidString)")
        let live = AgentsLive.gather(
            daemonSocket: missing,
            hcPath: "/tmp/tob-agents-live-no-such-hc-\(UUID().uuidString)"
        )
        XCTAssertFalse(live.rune.available)
        XCTAssertTrue(live.rune.reason?.contains("not serving") == true, live.rune.reason ?? "no reason")
        XCTAssertFalse(live.herdr.available)
        XCTAssertEqual(live.count, 0)
    }
}

    // The #119 lesson: a command's tests exercising its handler is not the
    // command being reachable — pin the registered surface.
    func testRegisteredSurfaceExposesTheAgentsCommand() {
        let topLevel = TobSurface.registeredEntries()
            .filter { $0.path.count == 1 }
            .map { $0.path[0] }
        XCTAssertTrue(topLevel.contains("agents"), "FR-1's `tob agents` must be registered on the root surface: \(topLevel)")
    }

    // FR-2 real path: the cap reads the real seats file shape ([agents] table
    // in tob.toml), through the same resolver the commands use.
    func testAgentsMaxLiveReadsTheRealConfigShape() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-agents-cap-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let toml = """
        [agents]
        max_live = 3

        [seats.qwen4]
        harness = "herdr"
        """
        try toml.write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        XCTAssertEqual(try SeatsConfig.agentsMaxLive(inHome: home), 3)
        // No [agents] table: no cap, the current behavior.
        let noCap = home.appendingPathComponent("tocap.toml")
        try "seats-only".write(to: noCap, atomically: true, encoding: .utf8)
        let emptyHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-agents-nocap-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: emptyHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyHome) }
        XCTAssertNil(try SeatsConfig.agentsMaxLive(inHome: emptyHome))
        // Garbage is refused, never guessed.
        try "[agents]\nmax_live = lots\n".write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try SeatsConfig.agentsMaxLive(inHome: home)) { error in
            guard case SeatsError.invalidAgentsCap = error else { return XCTFail("wrong error: \(error)") }
        }
    }
