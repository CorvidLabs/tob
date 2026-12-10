import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/**
 Real-path tests for the seats-harness implementation slice (T6, REQ-core-24/25).
 
 - A REAL `hc` (Herdr Core) session: spawn a trivial shell through the `herdr`
   backend, wait the turn-less launch, send, wait, read back, kill.
 - The 200 KB streaming child: a real child process producing 200 KB of output
   must complete (the measured 64-70 KB pipe-buffer hang behind
   `tob hc read --lines N`).
 
 No mock servers, no RPC harnesses — the house rule (TOB-9). Everything here runs
 the real `hc` binary against the real local core.
 */
final class HarnessRealPathTests: XCTestCase {

    private var harness: HerdrHarness?
    private var spawned: [String] = []

    /// Resolve the real hc binary: TOB_HC env, then PATH, then ~/.local/bin.
    /// Returns nil when absent; callers that need a real session skip honestly
    /// (the real-hc gate is enforced on machines that have hc).
    private static func resolveHc() -> String? {
        let env = ProcessInfo.processInfo.environment
        let fm = FileManager.default
        func usable(_ p: String) -> Bool {
            var isDir: ObjCBool = false
            return fm.isExecutableFile(atPath: p) && fm.fileExists(atPath: p, isDirectory: &isDir)
                && !isDir.boolValue
        }
        if let p = env["TOB_HC"], usable(p) { return p }
        var dirs = (env["PATH"] ?? "").split(separator: ":").map { String($0) }
        dirs.append("\(NSHomeDirectory())/.local/bin")
        for d in dirs {
            let p = "\(d)/hc"
            if usable(p) { return p }
        }
        return nil
    }

    /// Real-hc tests call this first: skip honestly when no hc is present (the
    /// hosted runner has none — herdr-core is private and ships no binary;
    /// Leif's 2026-12-05 call: the real-hc gate stays local, where hc exists).
    /// The portable tests in this class (file store, seat resolution, launch
    /// decoding) always run, on CI included.
    func requireHc() throws -> HerdrHarness {
        guard let hc = Self.resolveHc() else {
            throw XCTSkip("hc not found (set TOB_HC or put hc on PATH); the real-hc gate is enforced on machines with hc")
        }
        let env = ProcessInfo.processInfo.environment
        var isolated = env
        isolated["HC_SESSION"] = "rp-\(UUID().uuidString.prefix(4))"
        isolated["TOB_SESSIONS"] = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("tob-harness-real-sessions-\(UUID().uuidString.prefix(8))", isDirectory: true).path
        let harness = HerdrHarness(client: HcClient(executable: hc), environment: isolated)
        self.harness = harness
        return harness
    }

    override func setUpWithError() throws {
        // No class-wide gating here: the portable tests must run everywhere.
        // hc-dependent tests acquire their harness through requireHc().
    }

    override func tearDownWithError() throws {
        // Kill only what this test spawned — never the first `hc ls` listing.
        guard let harness else { return }
        for id in spawned { _ = try? harness.kill(id) }
        spawned.removeAll()
    }

    // MARK: - real hc session: spawn -> wait launch -> send -> wait -> read -> kill

    /// A real `hc` session driven through the `herdr` backend: a plain shell
    /// command launches turn-less (`.no_turn`), a send + wait settles, the reply
    /// comes back through `read`, and teardown kills the terminal.
    func testRealHcSessionSpawnSendWaitReadKillTypedOutcomes() throws {
        let harness = try requireHc()
        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-real-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: cwd) }

        let sessionAddress = Self.uniqueHarnessAddress()
        let (sessionID, launchHandle) = try harness.spawn(
            name: sessionAddress,
            task: "/bin/sh -c 'read line; echo \"got:$line\"'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertFalse(sessionID.isEmpty)
        spawned.append(sessionID)

        // A plain command run has no launch turn: the launch handle is turn-less
        // and `wait` returns the typed `.no_turn` outcome immediately.
        let launchOutcome = try harness.wait(launchHandle, timeout: 10)
        XCTAssertEqual(launchOutcome, .noTurn, "a plain command run launches without a turn")

        // Send + wait on the real terminal.
        let sendHandle = try harness.send(sessionID, text: "hello-harness")
        let sendOutcome = try harness.wait(sendHandle, timeout: 60)
        XCTAssertEqual(sendOutcome, .done, "the send turn was observed through hc send --wait and settled done")

        // Read the reply back.
        let transcript = try harness.read(sessionID)
        XCTAssertTrue(transcript.text.contains("got:hello-harness"), "the reply came back through the real terminal: \(transcript.text)")

        try harness.kill(sessionID)
    }

    // MARK: - refused launch (REQ-core-24 AC: refused launches surface as an error outcome)

    /// A refused launch (`first_message.sent == false`) surfaces as an error
    /// outcome carrying the refusal reason. No live `hc` refusal trigger is
    /// deterministic from here, so the launch mapping is driven through a
    /// captured real `hc run --json` payload.
    func testRefusedLaunchSurfacesErrorOutcome() throws {
        let capturedRunJSON = """
        {
          "address": "t9",
          "state": "live",
          "exit_code": 0,
          "first_message": {
            "sent": false,
            "started": false,
            "turn": null,
            "reason": "agent busy"
          }
        }
        """
        let decoded = try JSONDecoder().decode(HarnessRunResult.self, from: Data(capturedRunJSON.utf8))
        let plan = HerdrHarness.launchPlan(from: decoded)
        XCTAssertNil(plan.turn)
        XCTAssertEqual(plan.outcome, .error("agent busy"))
    }

    /// Grok round-4 MAJOR B: the LIVE trust-blocked capture is top-level
    /// state "live" with the nested program status "blocked" and sent:false
    /// (t1sj: hc get state live, status.state blocked, first_message.sent
    /// false). That shape must settle .blocked (exit 9), not .error (exit 1).
    func testLiveStateWithNestedBlockedStatusAndRefusedSentMapsToBlocked() throws {
        let liveBlockedJSON = """
        {
          "address": "t1sj",
          "state": "live",
          "exit_code": 0,
          "status": { "state": "blocked" },
          "first_message": {
            "sent": false,
            "started": false,
            "turn": null,
            "reason": "t1sj is blocked (permission); typing would answer its dialog"
          }
        }
        """
        let decoded = try JSONDecoder().decode(HarnessRunResult.self, from: Data(liveBlockedJSON.utf8))
        XCTAssertTrue(decoded.isBlocked, "the nested status.state blocked is a blocked terminal")
        let plan = HerdrHarness.launchPlan(from: decoded)
        XCTAssertNil(plan.turn)
        XCTAssertEqual(plan.outcome, .blocked)
    }

    /// The refusal is an error only when NO blocked shape is present anywhere
    /// (top-level or nested): a plain busy refusal stays an error.
    func testRefusedSentWithoutAnyBlockedShapeStaysError() throws {
        let liveErrorJSON = """
        {
          "address": "t9",
          "state": "live",
          "exit_code": 0,
          "status": { "state": "working" },
          "first_message": {
            "sent": false,
            "started": false,
            "turn": null,
            "reason": "agent busy"
          }
        }
        """
        let decoded = try JSONDecoder().decode(HarnessRunResult.self, from: Data(liveErrorJSON.utf8))
        XCTAssertFalse(decoded.isBlocked)
        let plan = HerdrHarness.launchPlan(from: decoded)
        XCTAssertEqual(plan.outcome, .error("agent busy"))
    }

    /// PR-#112 review finding 3: the status decode is type-lenient — hc send
    /// and hc wait carry a plain STRING status ("working"); if a run payload
    /// ever does, the decode must not throw and must simply not be blocked.
    func testStringStatusPayloadDecodesWithoutThrowing() throws {
        let stringStatusJSON = """
        {
          "address": "t9",
          "state": "live",
          "exit_code": 0,
          "status": "working",
          "first_message": {
            "sent": true,
            "started": true,
            "turn": 3,
            "reason": null
          }
        }
        """
        let decoded = try JSONDecoder().decode(HarnessRunResult.self, from: Data(stringStatusJSON.utf8))
        XCTAssertFalse(decoded.isBlocked, "a string status is not a blocked terminal")
        let plan = HerdrHarness.launchPlan(from: decoded)
        XCTAssertEqual(plan.turn, 3)
        XCTAssertNil(plan.outcome, "a launched turn records no launch outcome")
    }

    // MARK: - the 200 KB streaming child

    /// REQ-core-14: a real child producing 200 KB must complete (the measured
    /// 64-70 KB pipe-buffer hang). The streaming reader consumes stdout while the
    /// child runs, so the pipe never fills.
    func testLargeChildOutputCompletesWithoutHanging() throws {
        let result = try Shell.run(
            "/bin/sh",
            arguments: ["-c", "yes 'x' | head -c 200000"]
        )
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.standardOutput.count, 200_000)
    }

    /// F1 (fix round): a turn whose child exits non-zero is a failure — the
    /// outcome must surface as `.error`, not settle as a settled `.done`. Drives
    /// a real failing command through a real `hc` send/wait cycle.
    func testRealHcTurnExitingNonZeroSurfacesErrorOutcome() throws {
        let harness = try requireHc()
        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-fail-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: cwd) }

        let sessionAddress = Self.uniqueHarnessAddress()
        let (sessionID, launchHandle) = try harness.spawn(
            name: sessionAddress,
            task: "/bin/sh -c 'read line; echo \"got:$line\"; exit 3'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true)
        )
        spawned.append(sessionID)
        let launchOutcome = try harness.wait(launchHandle, timeout: 10)
        XCTAssertEqual(launchOutcome, .noTurn, "a plain command run launches without a turn")

        let sendHandle = try harness.send(sessionID, text: "boom")
        let sendOutcome = try harness.wait(sendHandle, timeout: 60)
        XCTAssertEqual(sendOutcome, .error("turn exited with code 3"))
    }

    // MARK: - cross-process outcome persistence (party-cast-1 build step 2)

    /// A turn no tob process ever settled reports the honest `.unobserved`
    /// outcome — never an invented state — when the session store holds no
    /// record for it.
    func testWaitOnTurnWithoutAnyRecordReportsHonestUnobservedOutcome() throws {
        let store = HarnessSessionStore(
            root: FileManager.default.temporaryDirectory
                .appendingPathComponent("tob-harness-store-unobserved-\(UUID().uuidString)", isDirectory: true)
        )
        // The wait path consults the hc client before the store, so this is a
        // real-hc test: skip honestly where hc is absent.
        guard let hcExecutable = Self.resolveHc() else {
            throw XCTSkip("hc not found (set TOB_HC or put hc on PATH); the real-hc gate is enforced on machines with hc")
        }
        let harness = HerdrHarness(
            client: HcClient(executable: hcExecutable),
            environment: ProcessInfo.processInfo.environment,
            sessionStore: store
        )
        let outcome = try harness.wait(HarnessTurn(session: "tob-unobserved-0000", turn: 7), timeout: nil)
        XCTAssertEqual(outcome, .unobserved)
    }

    /// Cross-process outcome persistence: a spawn + send settle written by one
    /// harness instance (one tob process) is read back by a second harness
    /// instance over the same session store (the next invocation) — the launch
    /// outcome written at spawn and the turn outcome written at send both come
    /// from the persisted session record.
    func testOutcomeRecordsPersistAcrossHarnessInstancesThroughTheSessionStore() throws {
        let storeRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-store-persist-\(UUID().uuidString)", isDirectory: true)
        let store = HarnessSessionStore(root: storeRoot)
        _ = try requireHc()
        let env = ProcessInfo.processInfo.environment
        var isolated = env
        isolated["HC_SESSION"] = "rp-\(UUID().uuidString.prefix(4))"
        let harness = HerdrHarness(client: HcClient(executable: Self.resolveHc()!), environment: isolated, sessionStore: store)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-persist-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: cwd) }

        let sessionAddress = Self.uniqueHarnessAddress()
        let (sessionID, launchHandle) = try harness.spawn(
            name: sessionAddress,
            task: "/bin/sh -c 'read line; echo \"got:$line\"'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true)
        )
        spawned.append(sessionID)

        XCTAssertEqual(try harness.wait(launchHandle, timeout: 10), .noTurn, "a plain command run launches without a turn")

        let sendHandle = try harness.send(sessionID, text: "persist-me")
        XCTAssertEqual(try harness.wait(sendHandle, timeout: 60), .done, "the send turn was observed and settled")

        // The next invocation: a fresh harness instance over the same store reads
        // the recorded outcomes back instead of guessing.
        let nextHarness = HerdrHarness(
            client: HcClient(executable: Self.resolveHc() ?? "/usr/bin/hc"),
            environment: env,
            sessionStore: store
        )
        XCTAssertEqual(try nextHarness.wait(launchHandle, timeout: 10), .noTurn, "the launch outcome written at spawn is readable by a later invocation")
        XCTAssertEqual(try nextHarness.wait(sendHandle, timeout: 60), .done, "the turn outcome written at send is readable by a later invocation")
    }

    /// The session record file itself is written under the sessions root and
    /// read back by a second store instance over the same root.
    func testSessionRecordRoundTripsThroughTheFileStore() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-store-roundtrip-\(UUID().uuidString)", isDirectory: true)
        let store = HarnessSessionStore(root: root)
        try store.save(HarnessSessionRecord(session: "t77", launchOutcome: .noTurn, launchTurn: nil, turns: [:]))
        let reloaded = try store.load(session: "t77")
        XCTAssertEqual(reloaded?.session, "t77")
        XCTAssertEqual(reloaded?.launchOutcome, .noTurn)
        XCTAssertNil(reloaded?.launchTurn)
        XCTAssertNil(reloaded?.outcome(forTurn: 3))

        let nextStore = HarnessSessionStore(root: root)
        XCTAssertEqual(try nextStore.load(session: "t77")?.launchOutcome, .noTurn)
        XCTAssertEqual(try nextStore.load(session: "missing-session-xyz"), nil)
    }

    /// Concurrent saves from two store instances over the same root keep the
    /// records intact: the save is an atomic replace, so a concurrent reader (or
    /// a second instance settling the same session) never observes a torn record
    /// — the same read-modify-write race class the ledger hit.
    func testConcurrentSessionSavesFromTwoInstancesKeepRecordsIntact() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-harness-store-concurrent-\(UUID().uuidString)", isDirectory: true)
        let storeA = HarnessSessionStore(root: root)
        let storeB = HarnessSessionStore(root: root)

        DispatchQueue.concurrentPerform(iterations: 6) { index -> Void in
            let store = index % 2 == 0 ? storeA : storeB
            let record = HarnessSessionRecord(session: "cs-\(index)", launchOutcome: .noTurn, launchTurn: nil, turns: ["1": .done])
            do {
                try store.save(record)
            } catch {
                // A failed save surfaces on the read side: the load below asserts
                // the records came back intact.
            }
        }

        for index in 0..<6 {
            let loaded = try storeA.load(session: "cs-\(index)")
            XCTAssertNotNil(loaded, "the concurrent save of session cs-\(index) left an intact record")
        }
    }

    // MARK: - helpers

    /// hc `--name` is 1-32 of a-z 0-9 - _ , starting with a letter or digit and
    /// not shaped like a terminal id (`t7`).
    private static func uniqueHarnessAddress() -> String {
        let alphabet = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        var result = "harness-"
        for _ in 0..<12 {
            result += String(alphabet.randomElement()!)
        }
        return String(result.prefix(30))
    }

    // MARK: - seat resolution (T4, REQ-core-25)

    /// A seat naming an unknown harness refuses with a plain error.
    func testSeatResolveRefusesUnknownHarness() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-harness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try """
        [seats.flint-worker]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        harness = "does-not-exist"
        """.write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        try """
        [providers.omlx]
        name = "omlx"
        """.write(to: home.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)

        XCTAssertThrowsError(try SeatConfig.resolve(name: "flint-worker", inHome: home)) { error in
            guard let seatError = error as? SeatError, case .unknownHarness = seatError else {
                return XCTFail("expected .unknownHarness, got \(error)")
            }
        }
    }

    /// An unknown seat refuses plainly.
    func testSeatResolveRefusesUnknownSeat() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-unknown-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        XCTAssertThrowsError(try SeatConfig.resolve(name: "nope", inHome: home)) { error in
            guard let seatError = error as? SeatError, case .unknownSeat = seatError else {
                return XCTFail("expected .unknownSeat, got \(error)")
            }
        }
    }

    /// An incomplete seat (missing a bound field) refuses with a plain error.
    func testSeatResolveRefusesIncompleteSeat() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-incomplete-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try """
        [seats.half]
        runtime = "pi"
        """.write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)

        XCTAssertThrowsError(try SeatConfig.resolve(name: "half", inHome: home)) { error in
            guard let seatError = error as? SeatError, case .incompleteSeat = seatError else {
                return XCTFail("expected .incompleteSeat, got \(error)")
            }
        }
    }

    /// An unknown provider refuses plainly.
    func testSeatResolveRefusesUnknownProvider() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-provider-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try """
        [seats.flint-worker]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "nope"
        harness = "herdr"
        """.write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)

        XCTAssertThrowsError(try SeatConfig.resolve(name: "flint-worker", inHome: home)) { error in
            guard let seatError = error as? SeatError, case .unknownProvider = seatError else {
                return XCTFail("expected .unknownProvider, got \(error)")
            }
        }
    }

    /// Resolution is by explicit binding only: no environment override may
    /// change a resolved seat's binding (TOB-5 as amended, REQ-core-25).
    func testSeatResolveIgnoresEnvironmentOverrides() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-env-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try """
        [seats.flint-worker]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        harness = "herdr"
        """.write(to: home.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        try """
        [providers.omlx]
        name = "omlx"
        """.write(to: home.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)

        setenv("TOB_HARNESS", "rune-shell", 1)
        defer { setenv("TOB_HARNESS", "", 1) }
        setenv("TOB_SEAT", "cloud-reviewer", 1)
        defer { setenv("TOB_SEAT", "", 1) }

        let seat = try SeatConfig.resolve(name: "flint-worker", inHome: home)
        XCTAssertEqual(seat.harness, "herdr")
        XCTAssertEqual(seat.provider, "omlx")
    }

    /// The seats-file override reaches the resolver, and the providers file
    /// still resolves from the config home: reusing the override as the
    /// providers path made every seat of a `TOB_SEATS`-pointed roster refuse as
    /// unknown-provider (REQ-core-25, TOB-5).
    func testSeatResolveTakesTheSeatsFileOverrideNotTheProvidersPath() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-seat-override-\(UUID().uuidString)", isDirectory: true)
        let override = home.appendingPathComponent("elsewhere/tob.toml", isDirectory: false)
        try FileManager.default.createDirectory(at: override.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try """
        [providers.omlx]
        name = "omlx"
        """.write(to: home.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        try """
        [seats.flint-worker]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        harness = "herdr"
        """.write(to: override, atomically: true, encoding: .utf8)

        let seat = try SeatConfig.resolve(name: "flint-worker", inHome: home, env: override.path)
        XCTAssertEqual(seat.model, "omlx/flint-oQ4e", "the seat comes from the override file")
        XCTAssertEqual(seat.provider, "omlx", "the provider resolves from the config home, not the override path")

        try """
        [seats.flint-worker]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "nope"
        harness = "herdr"
        """.write(to: override, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try SeatConfig.resolve(name: "flint-worker", inHome: home, env: override.path)) { error in
            guard case SeatsError.unknownProvider(let name) = error else {
                return XCTFail("an unknown provider must refuse plainly, got \(error)")
            }
            XCTAssertEqual(name, "nope")
        }
    }
}
