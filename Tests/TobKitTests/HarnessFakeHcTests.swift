import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/**
 Fake-`hc` tests for the `herdr` backend (agent-safety-1 scope 1, B3): a REAL
 `HerdrHarness` driving a FAKE `hc` executable — a bash script that records its
 argv to a file and answers canned JSON — so the launch-handle wait, the settle
 mapping and the advisor round's shared deadline are proven through the real
 backend code without a mock server or RPC harness (TOB-9: the real path is under
 test, here the real thing is `HerdrHarness` and only the remote `hc` is faked).
 */
final class HarnessFakeHcTests: XCTestCase {

    // MARK: - fixtures

    private var scriptURL: URL!
    private var argsFileURL: URL!
    private var harness: HerdrHarness!
    private var fakeHcMode = "ok"
    private var fakeHcRefuseSeat = ""

    override func setUpWithError() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        scriptURL = dir.appendingPathComponent("fake-hc.sh", isDirectory: false)
        let script = """
        #!/bin/bash
        echo "$@" >> "$FAKE_HC_ARGS_FILE"
        cmd="$1"
        name=""
        prev=""
        for a in "$@"; do
          if [ "$prev" = "--name" ]; then name="$a"; fi
          prev="$a"
        done
        case "$cmd" in
          run)
            if [ -n "$FAKE_HC_REFUSE_SEAT" ] && [ "$name" = "$FAKE_HC_REFUSE_SEAT" ]; then
              echo '{"error":{"kind":"refused","message":"the launch was refused"}}' >&2
              exit 1
            fi
            if [ "$FAKE_HC_MODE" = "trust-refused" ]; then
              printf '{"address":"t9f","state":"blocked","exit_code":0,"first_message":{"sent":false,"started":false,"turn":null,"reason":"typing would answer its dialog"}}\n'
            elif [ "$FAKE_HC_MODE" = "trust-run-blind" ]; then
              # PR-#112 review finding 2: the run payload itself carries NO
              # blocked shape — the live evidence was an hc get capture.
              printf '{"address":"t9f","state":"live","exit_code":0,"first_message":{"sent":false,"started":false,"turn":null,"reason":"t9f is blocked (permission); typing would answer its dialog"}}\n'
            else
              printf '{"address":"t9f","state":"working","exit_code":0,"first_message":{"sent":true,"started":true,"turn":3,"reason":null}}\n'
            fi
            ;;
          send)
            printf '{"started":true,"status":"done","turn":3,"wait":{"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":3}}\n'
            ;;
          wait)
            if [ "$FAKE_HC_MODE" = "hang" ]; then
              printf '{"children":[],"ended":false,"exit_code":null,"reason":"working","status":"working","turn":3}\n'
            elif [ "$FAKE_HC_MODE" = "message" ]; then
              printf '{"children":[],"ended":false,"exit_code":null,"reason":"message","status":null,"turn":3}\n'
            elif [ "$FAKE_HC_MODE" = "message-working" ]; then
              printf '{"children":[],"ended":false,"exit_code":null,"reason":"message","status":"working","turn":3}\n'
            elif [ "$FAKE_HC_MODE" = "message-error" ]; then
              printf '{"children":[],"ended":false,"exit_code":null,"reason":"message","status":"error","turn":3}\n'
            elif [ "$FAKE_HC_MODE" = "missing" ]; then
              printf '{"error":{"kind":"not_found","message":"no terminal","hint":"see hc ls --all"}}' >&2
              exit 3
            elif [ "$FAKE_HC_MODE" = "trust-blocked" ]; then
              printf '{"children":[],"ended":true,"exit_code":0,"reason":"status","status":"blocked","turn":3}\n'
            elif [ "$FAKE_HC_MODE" = "exit3" ]; then
              printf '{"children":[],"ended":true,"exit_code":3,"reason":"exit","status":null,"turn":3}\n'
            else
              printf '{"children":[],"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":3}\n'
            fi
            ;;
          read)
            printf '{"complete":true,"how":"screen","text":"PASS — all fixes verified.","why":null}\n'
            ;;
          get)
            if [ "$FAKE_HC_MODE" = "trust-run-blind" ]; then
              # The follow-up the harness must make on a refused launch with
              # no blocked shape: the terminal itself IS blocked (t1sj live
              # capture: state live, status.state blocked).
              printf '{"address":"t9f","state":"live","status":{"state":"blocked","kind":"permission","msg":"Trust project folder?"},"name":"x","template":null,"turn":0}\n'
            else
              printf '{"address":"t9f","state":"done","status":{"state":"done"},"name":"x","template":null,"turn":3}\n'
            fi
            ;;
          kill)
            printf '{"stopped":true}\n'
            ;;
          ls)
            printf '{"terminals":[],"hidden_finished":0}\n'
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

        argsFileURL = dir.appendingPathComponent("fake-hc-args.log", isDirectory: false)
        harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)
    }

    override func tearDownWithError() throws {}

    private static func makeFakeHarness(scriptPath: String, argsFile: String, mode: String, refuseSeat: String) -> HerdrHarness {
        var env = ProcessInfo.processInfo.environment
        env["FAKE_HC_ARGS_FILE"] = argsFile
        env["FAKE_HC_MODE"] = mode
        env["FAKE_HC_REFUSE_SEAT"] = refuseSeat
        env["FAKE_HC_ADDR"] = "t9f"
        return HerdrHarness(
            client: HcClient(executable: scriptPath),
            environment: env,
            sessionStore: HarnessSessionStore(root: URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tob-fake-hc-sessions-\(UUID().uuidString)", isDirectory: true))
        )
    }

    // MARK: - launch-handle wait honours the backend settle

    /// The launch handle's wait is bounded by the conductor-side timeout handed
    /// to the backend (`hc wait --timeout`) and maps a backend that has not
    /// settled to the honest timeout error.
    func testFakeHcLaunchWaitTimesOutWhenTheBackendDoesNotSettle() throws {
        fakeHcMode = "hang"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-1",
            task: "/bin/sh -c 'read line'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen38-reviewer")
        )
        XCTAssertEqual(sessionID, "t9f", "the fake hc names the canned session")

        let outcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(outcome, .error("timed out waiting for turn 3"), "an unsettled backend turn is the honest timeout error")
    }

    /// A wait the agent's report message ended (`ended:false, reason:message`)
    /// is the turn's settle — done, not a timeout (caught live in the
    /// 2026-12-06 harness bench).
    func testFakeHcWaitEndedByTheAgentMessageSettlesDone() throws {
        fakeHcMode = "message"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-3",
            task: "/bin/sh -c 'read line'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen38-reviewer")
        )
        XCTAssertEqual(sessionID, "t9f", "the fake hc names the canned session")

        let outcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(outcome, .done, "the agent's report message ends the wait as the turn's settle, not a timeout")
    }

    /// A message-ended wait whose program is still working (a mid-turn note,
    /// status working) is an interruption, not a settle: unobserved, and never
    /// persisted as a done (qwen4 review of the bench change).
    func testFakeHcWaitMessageWhileStillWorkingIsNotAPersistedDone() throws {
        fakeHcMode = "message-working"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-4",
            task: "/bin/sh -c 'read line'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen38-reviewer")
        )
        let outcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(outcome, .unobserved, "a mid-turn message is not the turn's settle")
        // And it must not persist: a later wait on the same turn re-asks hc.
        let replay = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(replay, .unobserved, "the unobserved answer is not replayed from the store; the store must not hold it")
    }

    /// A message-ended wait whose program errored is an error outcome, never a
    /// done (glm53 review finding A: unrecognized status must not fall through
    /// to done).
    func testFakeHcWaitMessageWithErrorStatusIsAnError() throws {
        fakeHcMode = "message-error"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-5",
            task: "/bin/sh -c 'read line'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen38-reviewer")
        )
        let outcome = try harness.wait(launchHandle, timeout: 5)
        guard case .error = outcome else {
            return XCTFail("a message-ended wait with status error must be an error outcome, got \(outcome)")
        }
    }

    /// The send wait is bounded by the conductor-side timeout handed to the
    /// backend and maps an unsettled turn to a timeout error, never to a done.
    func testFakeHcSendWaitTimesOutWhenTheBackendDoesNotSettle() throws {
        fakeHcMode = "hang"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, _launchHandle) = try harness.spawn(
            name: "herd-fake-2",
            task: "/bin/sh -c 'read line'",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen38-reviewer")
        )
        let sendHandle = try harness.send(sessionID, text: "the council reviews the fix round")
        let outcome = try harness.wait(sendHandle, timeout: 7)
        XCTAssertEqual(outcome, .error("timed out waiting for turn 3"), "an unsettled send turn is the honest timeout error, not a done")
    }

    /// A backend that answers `not_found` maps to the honest `.unobserved` — no
    /// turn was ever observed for it.
    func testFakeHcWaitOnAMissingTerminalReportsUnobserved() throws {
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: "missing", refuseSeat: fakeHcRefuseSeat)

        let outcome = try harness.wait(HarnessTurn(session: "tmissing", turn: 1), timeout: 5)
        XCTAssertEqual(outcome, .unobserved, "a backend not_found is the honest unobserved outcome")
    }

    /// A backend turn that exits non-zero is an error outcome, never a done.
    func testFakeHcWaitOnTurnExitingNonZeroSurfacesError() throws {
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: "exit3", refuseSeat: fakeHcRefuseSeat)

        let outcome = try harness.wait(HarnessTurn(session: "t9f", turn: 3), timeout: 5)
        XCTAssertEqual(outcome, .error("turn exited with code 3"), "a non-zero turn exit is an error, not a done")
    }

    // MARK: - the trust-dialog fail-fast + delivery-order pins (t1r9 live finding)

    /// A herdr template launch whose terminal is blocked (pi's Trust-project-
    /// folder dialog) surfaces the honest `.blocked` outcome fast — the seat is
    /// never left silently blocked with the task undelivered, and the caller
    /// (tob harness run) maps it to exit 9 with a message naming the seat,
    /// the session id and the cwd to trust. The dialog is never auto-answered
    /// by tob code.
    func testFakeHcTemplateLaunchBlockedOnTrustDialogSurfacesBlockedOutcome() throws {
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: "trust-refused", refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-trust",
            task: "the dispatched task text",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        XCTAssertEqual(sessionID, "t9f", "the fake hc names the canned session")

        let outcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(outcome, .blocked, "the live trust-dialog shape (hc run exits 0 with sent:false and the terminal blocked) is the honest blocked outcome — not an error, not a timeout")
        // The conductor maps it to exit 9 (Agent.exitCode(for:)); no tob code
        // answers the dialog — the outcome carries no invented "done".
    }

    /// PR-#112 review finding 2: the `hc run --json` payload itself may not
    /// carry any blocked shape (the live evidence was an hc get capture). On a
    /// refused launch with no blocked shape, the harness MUST ask the terminal
    /// itself (`hc get --json`) before settling an error — a trust-blocked
    /// terminal settles .blocked (exit 9), never exit 1.
    func testFakeHcRefusedRunWithNoBlockedShapeAsksTheTerminalAndSettlesBlocked() throws {
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: "trust-run-blind", refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        let (sessionID, launchHandle) = try harness.spawn(
            name: "herd-fake-blind",
            task: "the dispatched task text",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        XCTAssertEqual(sessionID, "t9f", "the fake hc names the canned session")

        let outcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(outcome, .blocked, "a refused launch whose terminal hc get reports blocked settles .blocked — the follow-up ask is the honest path")
        // The follow-up really happened: the argv log carries the hc get.
        let logged = try String(contentsOf: argsFileURL, encoding: .utf8)
        XCTAssertTrue(logged.split(separator: "\n").contains { $0.hasPrefix("get t9f --json") }, "the harness must ask the terminal itself on a refused launch: \(logged)")
    }

    /// The delivery-order pin: the herdr launch payload is [template, task] —
    /// the template body first, the task second — the same order the rune path
    /// pins, so a dialog-swallowed task can never pass silently again.
    func testFakeHcTemplateLaunchDeliversBodyThenTask() throws {
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: "ok", refuseSeat: fakeHcRefuseSeat)

        let cwd = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)

        _ = try harness.spawn(
            name: "herd-fake-order",
            task: "the dispatched task text",
            cwd: cwd,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )

        let logged = try String(contentsOf: argsFileURL, encoding: .utf8)
        let runLine = logged.split(separator: "\n").first { $0.contains(" run ") || $0.hasPrefix("run ") } ?? ""
        guard let templateRange = runLine.range(of: "qwen4-worker"),
              let taskRange = runLine.range(of: "the dispatched task text") else {
            return XCTFail("the launch argv must carry the template and the task; logged: \(logged)")
        }
        XCTAssertLessThan(templateRange.lowerBound, taskRange.lowerBound, "the template body is delivered before the task")
    }

    // MARK: - the advisor round against the fake backend

    private func advisors() -> [CouncilFanout.CouncilAdvisor] {
        // agent-safety-1 scope 5: real digests so the pre-spawn binding check
        // (B5, wired into runCouncil) passes for the fake backend.
        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "advisor")
        return [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]
    }

    /// The shared round deadline bounds the whole round: a backend that never
    /// settles times every advisor out honestly and the round produces no
    /// verdict — never an invented one.
    func testFakeHcCouncilRoundTimesOutAgainstTheSharedRoundDeadline() async throws {
        fakeHcMode = "hang"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: fakeHcRefuseSeat)
        let verdictsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-council-verdicts-\(UUID().uuidString)", isDirectory: true)

        let round = try await CouncilFanout.runCouncil(
            harness: harness,
            advisors: advisors(),
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(10),
            verdictsRoot: verdictsRoot,
            roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: nil)
        )

        XCTAssertEqual(round.verdicts.count, 0, "a round whose backend never settles produces no verdict")
        XCTAssertEqual(round.timedOut.count, 2, "both advisors time out honestly, in party order")
        XCTAssertEqual(round.timedOut, ["astra", "fable"])
        XCTAssertEqual(round.errors, [], "a hang is a timeout, not a backend error")
    }

    /// One advisor's backend error does not discard the round: the failing
    /// seat is recorded as an error and the round continues to the other
    /// advisor's verdict.
    func testFakeHcCouncilErrorOnOneAdvisorDoesNotDiscardTheOther() async throws {
        fakeHcMode = "ok"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: "tob-astra")

        let verdictsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-council-verdicts-\(UUID().uuidString)", isDirectory: true)

        let round = try await CouncilFanout.runCouncil(
            harness: harness,
            advisors: advisors(),
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: verdictsRoot,
            roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: nil)
        )

        XCTAssertEqual(round.errors, ["astra"], "the refused launch is recorded as an error for its seat")
        XCTAssertEqual(round.timedOut, [], "the refused launch is an error, not a timeout")
        XCTAssertEqual(round.verdicts.count, 1, "the round continues past the failed advisor")
        XCTAssertEqual(round.verdicts.first?.seat ?? "", "fable", "the surviving advisor produced the verdict")
    }

    /// A fast fake backend settles the whole advisor round: each member that
    /// produced a settled turn yields its verdict from the reply.
    func testFakeHcCouncilRoundCollectsVerdictsFromTheFakeBackend() async throws {
        fakeHcMode = "ok"
        let harness = Self.makeFakeHarness(scriptPath: scriptURL.path, argsFile: argsFileURL.path, mode: fakeHcMode, refuseSeat: "")

        let verdictsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-hc-council-verdicts-\(UUID().uuidString)", isDirectory: true)

        let round = try await CouncilFanout.runCouncil(
            harness: harness,
            advisors: advisors(),
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: verdictsRoot,
            roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: nil)
        )

        XCTAssertEqual(round.verdicts.count, 2, "both advisors produced verdicts")
        XCTAssertEqual(round.timedOut, [], "no member timed out")
        XCTAssertEqual(round.errors, [], "no member errored")
        XCTAssertTrue(round.verdicts.allSatisfy { $0.outcome == .done }, "each verdict is a settled done")
    }
}