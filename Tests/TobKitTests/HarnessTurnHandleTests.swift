import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/**
 F4 (v0.4.0 review) — the harness send/wait turn-handle semantics per
 docs/DESIGN-harness-layer.md: a turn no tob process waited on records
 `.unobserved` instead of guessing from the terminal's current state, and
 `wait` on a recorded turn returns that turn's recorded outcome even after the
 terminal has advanced to later turns — without ever resending the input.

 A REAL `HerdrHarness` drives a FAKE `hc` executable whose turn counter moves
 (send increments it, get/wait report it), so the past-turn and reconnect
 cases are exercised through the real backend code with only the remote `hc`
 faked (TOB-9: the real path is under test).
 */
final class HarnessTurnHandleTests: XCTestCase {

    // MARK: - fixtures

    private var dir: URL!
    private var scriptURL: URL!
    private var argsFileURL: URL!
    private var turnFileURL: URL!
    private var storeRoot: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-turn-handle-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        scriptURL = dir.appendingPathComponent("fake-hc.sh", isDirectory: false)
        // A fake hc with a moving turn counter: `run` launches at turn 3, every
        // `send` increments the counter and reports the new turn, `get`/`wait`
        // report the counter. FAKE_HC_GONE=1 makes get/wait answer not_found.
        let script = """
        #!/bin/bash
        echo "$@" >> "$FAKE_HC_ARGS_FILE"
        cmd="$1"
        current=$(cat "$FAKE_HC_TURN_FILE" 2>/dev/null || echo 3)
        case "$cmd" in
          run)
            printf '{"address":"tadv","state":"working","exit_code":0,"first_message":{"sent":true,"started":true,"turn":3,"reason":null}}\\n'
            ;;
          send)
            current=$((current+1))
            echo "$current" > "$FAKE_HC_TURN_FILE"
            printf '{"started":true,"status":"working","turn":%s,"wait":null}\\n' "$current"
            ;;
          wait)
            if [ "$FAKE_HC_GONE" = "1" ]; then
              printf '{"error":{"kind":"not_found","message":"no terminal","hint":"see hc ls --all"}}' >&2
              exit 3
            fi
            printf '{"children":[],"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":%s}\\n' "$current"
            ;;
          get)
            if [ "$FAKE_HC_GONE" = "1" ]; then
              printf '{"error":{"kind":"not_found","message":"no terminal","hint":"see hc ls --all"}}' >&2
              exit 3
            fi
            printf '{"address":"tadv","state":"done","status":{"state":"done"},"name":"x","template":null,"turn":%s}\\n' "$current"
            ;;
          read)
            printf '{"complete":true,"how":"screen","text":"ok","why":null}\\n'
            ;;
          ls)
            printf '{"terminals":[],"hidden_finished":0}\\n'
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
        turnFileURL = dir.appendingPathComponent("fake-hc-turn", isDirectory: false)
        try "3".write(to: turnFileURL, atomically: true, encoding: .utf8)
        storeRoot = dir.appendingPathComponent("sessions", isDirectory: true)
    }

    private func makeHarness(gone: Bool = false) -> HerdrHarness {
        var env = ProcessInfo.processInfo.environment
        env["FAKE_HC_ARGS_FILE"] = argsFileURL.path
        env["FAKE_HC_TURN_FILE"] = turnFileURL.path
        env["FAKE_HC_GONE"] = gone ? "1" : "0"
        return HerdrHarness(
            client: HcClient(executable: scriptURL.path),
            environment: env,
            sessionStore: HarnessSessionStore(root: storeRoot)
        )
    }

    private func argvLines() -> [String] {
        guard let text = try? String(contentsOf: argsFileURL, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init)
    }

    private func callCount(_ command: String) -> Int {
        argvLines().filter { $0.hasPrefix("\(command) ") }.count
    }

    private func setCurrentTurn(_ turn: Int) throws {
        try "\(turn)".write(to: turnFileURL, atomically: true, encoding: .utf8)
    }

    // MARK: - F4: a turn no tob process waited on records .unobserved

    /// The reconnect case's fabrication, reproduced: process A sends a turn and
    /// dies before waiting on it; the terminal advances to a later turn; a
    /// second harness instance (the next tob invocation) asks about the past
    /// turn. `wait` must record and return `.unobserved` for that exact turn —
    /// never the terminal's current state attributed to a turn nobody watched.
    func testWaitOnAPastTurnNoTobWaitedOnRecordsUnobservedInsteadOfTheCurrentState() throws {
        let harnessA = makeHarness()
        let (sessionID, _) = try harnessA.spawn(
            name: "tob-turn-a",
            task: "/bin/sh -c 'read line'",
            cwd: dir,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        XCTAssertEqual(sessionID, "tadv")
        let sendHandle = try harnessA.send(sessionID, text: "fix the findings")
        XCTAssertEqual(sendHandle.turn, 4, "the fake backend numbers the sent turn")
        // A dies here: no wait on the sent turn, ever.

        // The terminal advances to a later turn (a later send outside this pair).
        try setCurrentTurn(5)

        // The next invocation: a fresh harness instance over the same store.
        let harnessB = makeHarness()
        let outcome = try harnessB.wait(sendHandle, timeout: 5)
        XCTAssertEqual(outcome, .unobserved, "a past turn no tob process waited on is the honest .unobserved, not the terminal's current state")
        XCTAssertEqual(callCount("wait"), 0, "the past turn is answered without observing the terminal's current state")

        // The delta: a turn no tob process waited on SHALL RECORD .unobserved.
        let record = try HarnessSessionStore(root: storeRoot).load(session: "tadv")
        XCTAssertEqual(record?.outcome(forTurn: 4), .unobserved, "the .unobserved answer is recorded for that exact turn")
    }

    /// A backend that answers `not_found` reports the honest `.unobserved` and
    /// records it: the turn can never be observed, so the recorded answer is
    /// stable for later invocations (no re-observation, no resend).
    func testWaitOnAMissingTerminalRecordsUnobservedForTheTurn() throws {
        let harness = makeHarness(gone: true)
        let outcome = try harness.wait(HarnessTurn(session: "tgone", turn: 1), timeout: 5)
        XCTAssertEqual(outcome, .unobserved, "a backend not_found is the honest unobserved outcome")

        let record = try HarnessSessionStore(root: storeRoot).load(session: "tgone")
        XCTAssertEqual(record?.outcome(forTurn: 1), .unobserved, "the unobserved outcome is recorded for the turn")

        let again = try harness.wait(HarnessTurn(session: "tgone", turn: 1), timeout: 5)
        XCTAssertEqual(again, .unobserved)
        XCTAssertEqual(callCount("wait"), 1, "the recorded answer is returned without observing again")
    }

    // MARK: - F4: wait on a recorded turn returns the recorded outcome, never resends

    /// The reconnect guarantee: a turn settled and recorded by one invocation
    /// stays answerable by a later one — the recorded outcome comes back even
    /// after the terminal has advanced to later turns, and no `hc send` is
    /// ever issued again (a retried wait never resends the input).
    func testWaitOnARecordedTurnReturnsTheRecordedOutcomeAfterTheTerminalAdvancedWithoutResending() throws {
        let harnessA = makeHarness()
        let (sessionID, _) = try harnessA.spawn(
            name: "tob-turn-b",
            task: "/bin/sh -c 'read line'",
            cwd: dir,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        let sendHandle = try harnessA.send(sessionID, text: "task one")
        XCTAssertEqual(try harnessA.wait(sendHandle, timeout: 5), .done, "the sending round observes its own turn live")
        let sendsAfterA = callCount("send")
        XCTAssertEqual(sendsAfterA, 1)

        // The terminal advances to a later turn.
        try setCurrentTurn(5)

        // The next invocation asks about the recorded past turn.
        let harnessB = makeHarness()
        let outcome = try harnessB.wait(sendHandle, timeout: 5)
        XCTAssertEqual(outcome, .done, "the recorded outcome for that exact turn comes back, not the terminal's current state")
        XCTAssertEqual(callCount("send"), sendsAfterA, "waiting on a recorded turn never resends the input")
    }

    // MARK: - F4: the live round still observes

    /// The conductor's own round is unaffected: a wait on the turn this process
    /// just sent observes the backend live and settles it.
    func testTheSendingRoundStillObservesItsOwnSentTurnLive() throws {
        let harness = makeHarness()
        let (sessionID, _) = try harness.spawn(
            name: "tob-turn-c",
            task: "/bin/sh -c 'read line'",
            cwd: dir,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        let sendHandle = try harness.send(sessionID, text: "task one")
        let outcome = try harness.wait(sendHandle, timeout: 5)
        XCTAssertEqual(outcome, .done, "the live round observes its own sent turn")
        XCTAssertGreaterThanOrEqual(callCount("wait"), 1, "the live round observes through the backend")
    }

    /// hc may number a turn's settle independently of the send response's turn
    /// (a fresh session's first send can report the banner turn while the
    /// settle lands one turn later). The process's own round still observes
    /// through that one-turn drift; a later invocation does not get to borrow
    /// the drift to fabricate an outcome for a past turn.
    func testOneTurnSettleDriftStillObservesForTheSendingRound() throws {
        let harness = makeHarness()
        let (sessionID, _) = try harness.spawn(
            name: "tob-turn-d",
            task: "/bin/sh -c 'read line'",
            cwd: dir,
            options: HarnessSpawnOptions(background: true, template: "qwen4-worker")
        )
        let sendHandle = try harness.send(sessionID, text: "task one")
        XCTAssertEqual(sendHandle.turn, 4)
        // The settle lands one turn past the send response's number.
        try setCurrentTurn(5)

        let outcome = try harness.wait(sendHandle, timeout: 5)
        XCTAssertEqual(outcome, .done, "the sending round observes through the one-turn settle drift")
    }
}
