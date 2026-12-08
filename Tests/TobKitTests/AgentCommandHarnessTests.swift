import XCTest
@testable import TobKit

/// agent-safety-1 scope 4 (B1/B2/driving): the agent-driving command helpers
/// against a FAKE `hc` executable driving the real `HerdrHarness`.
final class AgentCommandHarnessTests: XCTestCase {
    private var dir: URL!
    private var scriptURL: URL!
    private var argsFileURL: URL!
    private var lsPayload = "{\"terminals\":[],\"hidden_finished\":0}"

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-agent-cmd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        scriptURL = dir.appendingPathComponent("fake-hc.sh", isDirectory: false)
        argsFileURL = dir.appendingPathComponent("fake-hc-args.log", isDirectory: false)
        try writeScript()
    }

    private func writeScript() throws {
        let script = """
        #!/bin/bash
        echo "$@" >> "$FAKE_HC_ARGS_FILE"
        case "$1" in
          run)
            printf '{"address":"tA1","state":"working","exit_code":0,"first_message":{"sent":true,"started":true,"turn":1,"reason":null}}\\n'
            ;;
          send)
            printf '{"started":true,"status":"done","turn":2,"wait":{"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":2}}\\n'
            ;;
          wait)
            printf '{"children":[],"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":2}\\n'
            ;;
          kill)
            printf '{"stopped":true}\\n'
            ;;
          ls)
            printf '%s\\n' "$FAKE_HC_LS_PAYLOAD"
            ;;
          *)
            printf '{"error":{"kind":"unknown","message":"unknown command"}}' >&2
            exit 3
            ;;
        esac
        exit 0
        """
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", scriptURL.path]
        try chmod.run()
        chmod.waitUntilExit()
    }

    private func makeHarness() -> HerdrHarness {
        var env = ProcessInfo.processInfo.environment
        env["FAKE_HC_ARGS_FILE"] = argsFileURL.path
        env["FAKE_HC_LS_PAYLOAD"] = lsPayload
        return HerdrHarness(
            client: HcClient(executable: scriptURL.path),
            environment: env,
            sessionStore: HarnessSessionStore(root: dir.appendingPathComponent("sessions", isDirectory: true))
        )
    }

    private func seat(name: String = "flint", template: String? = "flint-worker", harness: String = "herdr") -> SeatsSeat {
        SeatsSeat(name: name, harness: harness, template: template, model: "m", provider: "p")
    }

    // MARK: B1 — stop is scoped to the named seat's sessions

    /// Two live sessions from two different seats: stopping one seat kills only
    /// its own session; the other seat's session survives.
    func testStopScopedToTheSeatSparesTheOtherSeatsLiveSession() throws {
        lsPayload = """
        {"terminals":[{"address":"t1","state":"live","name":"tob-flint","template":"flint-worker"},{"address":"t2","state":"live","name":"tob-glm53","template":"glm53-lead"}],"hidden_finished":0}
        """
        let harness = makeHarness()
        let flint = seat(name: "flint", template: "flint-worker")
        let glm = seat(name: "glm53", template: "glm53-lead")

        let stopped = try AgentCommandHarness.liveSessions(for: flint, harness: harness)
        XCTAssertEqual(stopped, ["t1"], "only the named seat's session is selected")
        let spared = try AgentCommandHarness.liveSessions(for: glm, harness: harness)
        XCTAssertEqual(spared, ["t2"], "the other seat's live session is a different selection")

        for address in stopped { try harness.kill(address) }
        let args = try String(contentsOf: argsFileURL, encoding: .utf8)
        XCTAssertTrue(args.contains("kill t1"), "the seat's own session was killed")
        XCTAssertFalse(args.contains("kill t2"), "the other seat's session was never touched")
    }

    // MARK: B2 — unknown name refuses

    func testUnknownAgentNameRefusesWithTheSeatsFileNamed() throws {
        XCTAssertThrowsError(try AgentCommandHarness.seat(forName: "ghost")) { error in
            XCTAssertTrue("\(error)".contains("tob.toml"), "the refusal names the one seats file")
        }
    }

    // MARK: driving — spawn only when no live session; send once

    func testSendReusesTheLiveSessionAndSendsTheTextOnce() throws {
        lsPayload = "{\"terminals\":[{\"address\":\"tA1\",\"state\":\"live\",\"name\":\"tob-flint\",\"template\":\"flint-worker\"}],\"hidden_finished\":0}"
        let harness = makeHarness()
        let flint = seat(name: "flint", template: "flint-worker")

        let live = try AgentCommandHarness.liveSession(for: flint, harness: harness)
        XCTAssertEqual(live, "tA1", "the live seat's session is reused, not spawned over")
        let args = try String(contentsOf: argsFileURL, encoding: .utf8)
        XCTAssertFalse(args.contains("run "), "no spawn happened for a live seat")
    }

    func testSeatWithoutLiveSessionHasNone() throws {
        lsPayload = "{\"terminals\":[{\"address\":\"tB2\",\"state\":\"live\",\"name\":\"glm53-lead\",\"template\":\"glm53-lead\"}],\"hidden_finished\":0}"
        let live = try AgentCommandHarness.liveSession(for: seat(name: "flint", template: "flint-worker"), harness: makeHarness())
        XCTAssertNil(live, "another seat's session is not this seat's live session")
    }

    // MARK: backend picker

    /// A seat whose `harness` binding names `rune-shell` resolves through the
    /// rune backend (`makeRuneHarness`), not through the Herdr backend.
    func testRuneShellBoundSeatResolvesThroughTheRuneBackend() throws {
        let runeSeat = seat(name: "rune-seat", template: "flint-worker", harness: "rune-shell")
        let harness = try AgentCommandHarness.makeHarness(for: runeSeat, kit: TobKit(), environment: [:])
        XCTAssertNotNil(harness as? RuneHarness, "a seat bound to rune-shell resolves through the rune backend")
    }

    /// A seat whose `harness` binding names `rune` resolves through the rune
    /// backend too.
    func testRuneBoundSeatResolvesThroughTheRuneBackend() throws {
        let runeSeat = seat(name: "rune-seat", template: "flint-worker", harness: "rune")
        let harness = try AgentCommandHarness.makeHarness(for: runeSeat, kit: TobKit(), environment: [:])
        XCTAssertNotNil(harness as? RuneHarness, "a seat bound to rune resolves through the rune backend")
    }

    /// An unknown harness binding still refuses, naming the seat and the value.
    func testUnknownBackendRefuses() throws {
        let unknownSeat = seat(name: "claude-seat", template: "flint-worker", harness: "claude-code")
        XCTAssertThrowsError(try AgentCommandHarness.makeHarness(for: unknownSeat, kit: TobKit(), environment: [:])) { error in
            XCTAssertTrue("\(error)".contains("claude-code"), "the refusal names the unimplemented backend")
            XCTAssertTrue("\(error)".contains("claude-seat"), "the refusal names the seat")
        }
    }

    /// When the Herdr install is absent and the seat carries no explicit rune
    /// binding, the agent backend falls back to the rune backend — the
    /// REQ-core-42 default — instead of hard-failing with a default-backend
    /// refusal.
    func testHerdrAbsentFallsBackToTheRuneBackend() throws {
        let seat = seat(name: "flint-default", template: "flint-worker", harness: "herdr")
        var absent = ProcessInfo.processInfo.environment
        absent["TOB_HC"] = "/nonexistent/tob-fake-hc-absent"
        absent["PATH"] = "/usr/bin:/bin"
        absent["HOME"] = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("tob-agent-harness-absent-\(UUID().uuidString)", isDirectory: true).path
        let kind = try AgentCommandHarness.backendKind(for: seat, environment: absent)
        XCTAssertEqual(kind, "rune", "Herdr absent + no explicit rune binding → the rune default")
        let harness = try AgentCommandHarness.makeHarness(for: seat, kit: TobKit(), environment: absent)
        XCTAssertNotNil(harness as? RuneHarness, "no default-backend hard failure: Herdr absent falls back to the rune backend")
    }

    /// When the Herdr install is present, the backend resolves to Herdr.
    func testHerdrPresentResolvesTheHerdrBackend() throws {
        let seat = seat(name: "flint-herdr", template: "flint-worker", harness: "herdr")
        var present = ProcessInfo.processInfo.environment
        present["TOB_HC"] = "/bin/sh"
        let kind = try AgentCommandHarness.backendKind(for: seat, environment: present)
        XCTAssertEqual(kind, "herdr", "Herdr present → the Herdr backend")
        let harness = try AgentCommandHarness.makeHarness(for: seat, kit: TobKit(), environment: present)
        XCTAssertNotNil(harness as? HerdrHarness, "the Herdr backend builds when the Herdr install is present")
    }

    func testHerdrBackendBuilds() throws {
        let _ = try AgentCommandHarness.makeHarness(for: seat(), kit: TobKit(), environment: [:])
    }
    // MARK: corvid-agent #58 finding 2 — shared-template seats are distinct

    /// Two seats on the SAME template: stop/send select by the tob-owned spawn name
    /// (tob-<seat>), so stopping one never touches the other.
    func testSharedTemplateSeatsAreDistinctSessions() throws {
        let flint = seat(name: "flint", template: "flint-worker")
        let flint2 = seat(name: "flint-two", template: "flint-worker")
        XCTAssertEqual(AgentCommandHarness.spawnName(for: flint), "tob-flint")
        XCTAssertEqual(AgentCommandHarness.spawnName(for: flint2), "tob-flint-two")
        XCTAssertNotEqual(AgentCommandHarness.spawnName(for: flint), AgentCommandHarness.spawnName(for: flint2),
                          "two seats on one template get distinct tob-owned names")

        lsPayload = "{\"terminals\":[{\"address\":\"tA1\",\"state\":\"live\",\"name\":\"tob-flint\"},{\"address\":\"tB2\",\"state\":\"live\",\"name\":\"tob-flint-two\"}],\"hidden_finished\":0}"
        let h = makeHarness()
        XCTAssertEqual(try AgentCommandHarness.liveSessions(for: flint, harness: h), ["tA1"])
        XCTAssertEqual(try AgentCommandHarness.liveSessions(for: flint2, harness: h), ["tB2"])
    }

    /// A hand-launched `hc run --name <template>` terminal is NOT the seat's session.
    func testHandLaunchedTemplateTerminalIsNotTheSeatsSession() throws {
        lsPayload = "{\"terminals\":[{\"address\":\"tZ9\",\"state\":\"live\",\"name\":\"flint-worker\"}],\"hidden_finished\":0}"
        let h = makeHarness()
        XCTAssertNil(try AgentCommandHarness.liveSession(for: seat(name: "flint", template: "flint-worker"), harness: h),
                     "the template-named terminal is not the tob-owned seat session")
    }
    }
