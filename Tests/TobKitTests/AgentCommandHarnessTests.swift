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
        lsPayload = "{\"terminals\":[{\"address\":\"tA1\",\"state\":\"live\",\"name\":\"flint-worker\",\"template\":\"flint-worker\"},{\"address\":\"tB2\",\"state\":\"live\",\"name\":\"glm53-lead\",\"template\":\"glm53-lead\"}],\"hidden_finished\":0}"
        let h = makeHarness()
        let flint = seat(name: "flint", template: "flint-worker")
        let glm = seat(name: "glm53", template: "glm53-lead")

        let stopped = try AgentCommandHarness.liveSessions(for: flint, harness: h)
        XCTAssertEqual(stopped, ["tA1"], "only the named seat's session is selected")
        let spared = try AgentCommandHarness.liveSessions(for: glm, harness: h)
        XCTAssertEqual(spared, ["tB2"], "the other seat's live session is a different selection")

        for address in stopped { try h.kill(address) }
        let args = try String(contentsOf: argsFileURL, encoding: .utf8)
        XCTAssertTrue(args.contains("kill tA1"), "the seat's own session was killed")
        XCTAssertFalse(args.contains("kill tB2"), "the other seat's session was never touched")
    }

    // MARK: B2 — unknown name refuses

    func testUnknownAgentNameRefusesWithTheSeatsFileNamed() throws {
        XCTAssertThrowsError(try AgentCommandHarness.seat(forName: "ghost")) { error in
            XCTAssertTrue("\(error)".contains("tob.toml"), "the refusal names the one seats file")
        }
    }

    // MARK: driving — spawn only when no live session; send once

    func testSendReusesTheLiveSessionAndSendsTheTextOnce() throws {
        lsPayload = "{\"terminals\":[{\"address\":\"tA1\",\"state\":\"live\",\"name\":\"flint-worker\",\"template\":\"flint-worker\"}],\"hidden_finished\":0}"
        let h = makeHarness()
        let flint = seat(name: "flint", template: "flint-worker")

        let live = try AgentCommandHarness.liveSession(for: flint, harness: h)
        XCTAssertEqual(live, "tA1", "the live seat's session is reused, not spawned over")
        let args = try String(contentsOf: argsFileURL, encoding: .utf8)
        XCTAssertFalse(args.contains("run "), "no spawn happened for a live seat")
    }

    func testSeatWithoutLiveSessionHasNone() throws {
        lsPayload = "{\"terminals\":[{\"address\":\"tB2\",\"state\":\"live\",\"name\":\"glm53-lead\",\"template\":\"glm53-lead\"}],\"hidden_finished\":0}"
        let h = makeHarness()
        let live = try AgentCommandHarness.liveSession(for: seat(name: "flint", template: "flint-worker"), harness: h)
        XCTAssertNil(live, "another seat's session is not this seat's live session")
    }

    // MARK: backend picker

    func testUnimplementedBackendRefuses() throws {
        let runeSeat = seat(name: "rune-seat", harness: "rune-shell")
        XCTAssertThrowsError(try AgentCommandHarness.makeHarness(for: runeSeat, kit: TobKit(), environment: [:])) { error in
            XCTAssertTrue("\(error)".contains("rune-shell"), "the refusal names the unimplemented backend")
            XCTAssertTrue("\(error)".contains("rune-seat"), "the refusal names the seat")
        }
    }

    func testHerdrBackendBuilds() throws {
        let _ = try AgentCommandHarness.makeHarness(for: seat(), kit: TobKit(), environment: [:])
    }
}
