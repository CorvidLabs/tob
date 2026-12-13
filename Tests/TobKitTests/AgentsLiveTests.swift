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
        let text = live.report(cap: 5, color: false)
        XCTAssertTrue(text.contains("🟢 t14z — live (herdr)"), text)
        XCTAssertTrue(text.contains("daemon-rune: the tob daemon is not serving"), text)
        XCTAssertTrue(text.contains("cap 5, live 1, headroom 4"), text)
        let uncapped = AgentsLive(rune: AgentsLiveSource(available: true), herdr: AgentsLiveSource(available: true)).report(cap: nil, color: false)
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

    // corvid-agent (PR #122) 1+2: the cap must FAIL CLOSED when a source is
    // unavailable (a down hc would zero the count and the cap would never
    // fire), and the refusal must be real at the COMMAND level — the binary
    // exits non-zero and claims no writer-guard record.
    func testCapUnknownRefusalNamesTheCapAndTheDeadSource() {
        let live = AgentsLive(
            rune: AgentsLiveSource(available: false, reason: "the tob daemon is not serving /tmp/sock (start it with: tob daemon run)"),
            herdr: AgentsLiveSource(available: false, reason: "hc exited non-zero (no such file)")
        )
        XCTAssertFalse(live.countKnown)
        let refusal = AgentsLive.capUnknownRefusal(cap: 3, live: live)
        XCTAssertTrue(refusal.contains("max_live is 3"), refusal)
        XCTAssertTrue(refusal.contains("count is unknown"), refusal)
        XCTAssertTrue(refusal.contains("daemon-rune:"), refusal)
        XCTAssertTrue(refusal.contains("herdr:"), refusal)
        let half = AgentsLive(
            rune: AgentsLiveSource(available: true, agents: [.init(name: "a", state: "working", source: "daemon-rune")]),
            herdr: AgentsLiveSource(available: false, reason: "hc exited non-zero")
        )
        XCTAssertFalse(half.countKnown, "one dead source makes the count unknown")
    }

    /// The real command path (the #119 lesson — reachable, not just the
    /// handler): `tob harness run` with max_live = 0, no daemon socket and a
    /// missing hc exits non-zero with the fail-closed refusal, and claims NO
    /// writer-guard record in the checkout.
    func testHarnessRunAtTheCapRefusesAtTheCommandLineWithoutClaimingTheGuard() throws {
        #if os(macOS)
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-cap-cmdpath-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        // The config layout the real resolver reads: $HOME/.config/tob/.
        let configDir = home.appendingPathComponent(".config/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        try """
        [agents]
        max_live = 0

        [seats.qwen4]
        harness = "herdr"
        runtime = "pi"
        model = "m"
        provider = "omlx"
        """.write(to: configDir.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        try """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:9/v1"
        api_key_ref = "test-only"
        """.write(to: configDir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        // A REAL checkout, pre-seeded with a live holder (this test process):
        // if the writer guard ran before the cap check, the refusal would be
        // the guard's "held by another live agent", not the cap's — the
        // stderr assertion then fails, so the ORDER is pinned, not just the
        // refusal (corvid-agent, PR #122 round 2). An empty .git would make
        // gitDirectory() bail and the ordering assertion can't fail.
        let checkout = home.appendingPathComponent("checkout", isDirectory: true)
        try FileManager.default.createDirectory(at: checkout, withIntermediateDirectories: true)
        let gitInit = Process()
        gitInit.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        gitInit.arguments = ["init", "-q", checkout.path]
        try gitInit.run(); gitInit.waitUntilExit()
        XCTAssertEqual(gitInit.terminationStatus, 0, "git init of the probe checkout failed")
        let holders = checkout.appendingPathComponent(".git/tob-writers", isDirectory: true)
        try FileManager.default.createDirectory(at: holders, withIntermediateDirectories: true)
        let me = ProcessInfo.processInfo.processIdentifier
        let seeded = "{\"pid\":\(me),\"cwd\":\"\(checkout.path)\",\"recordedAt\":\"\(ISO8601DateFormatter().string(from: Date()))\"}"
        try seeded.write(to: holders.appendingPathComponent("\(me).json"), atomically: true, encoding: .utf8)
        let binary = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // .../Tests/TobKitTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // repo root
            .appendingPathComponent(".build/debug/tob")
        guard FileManager.default.fileExists(atPath: binary.path) else {
            throw XCTSkip("the debug tob binary is not built; run swift build first")
        }
        let process = Process()
        process.executableURL = binary
        process.arguments = ["harness", "run", "qwen4", "cap probe", "--cwd", checkout.path]
        process.environment = [
            "HOME": home.path,
            "TOB_SEATS": configDir.appendingPathComponent("tob.toml").path,
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin", // no hc, no tob
        ]
        let pipe = Pipe()
        process.standardError = pipe
        process.standardOutput = Pipe()
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 1, "the capped harness run refuses at the command level")
        let stderr = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(stderr.contains("the live count is unknown"), stderr)
        XCTAssertTrue(stderr.contains("max_live is 0"), stderr)
        XCTAssertFalse(stderr.contains("held by another live agent"), "the writer guard ran before the cap check: \(stderr)")
        let left = try FileManager.default.contentsOfDirectory(atPath: holders.path)
        XCTAssertEqual(left, ["\(me).json"], "only the seeded holder; the refused run claimed nothing")
        #endif
    }

    // corvid-agent (PR #122, non-blocking): a quoted cap value goes through
    // parseTables' quote handling — pin that `max_live = "3"` is ACCEPTED as
    // the number 3 (config writers quote naturally; refusing it would be a
    // silent trap).
    func testQuotedMaxLiveIsAccepted() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-cap-quoted-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try "[agents]\nmax_live = \"3\"\n".write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        XCTAssertEqual(try SeatsConfig.agentsMaxLive(inHome: home), 3)
    }
}
