import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit
@testable import RuneCore

/**
 Stage-3 port tests for the rune Swift session core (`rune-harness-backend`
 change, stage 3): the pending-send settle rules, plus a REAL pty-driven
 session — scripted child, `printf` prompt, send and settle.

 No mock servers, no RPC harnesses. The settle rules are exercised as pure
 state (fixture-based), and the session itself is driven through the real
 forkpty path the way the CLI would call it.
 */
final class RuneSessionTests: XCTestCase {

    // MARK: - PendingSend settle rules (fixture-based, no pty)

    func testPendingSendKeepsWaitingUntilQuietPastSettleWindow() {
        let pending = RunePendingSend(
            cursor: 0, echo: "echo hello", now: 100, settleMs: 800,
            timeoutMs: 120_000, regex: nil, busyAtSend: false
        )
        XCTAssertTrue(pending.absorb(fresh: "tob@mac:~$ ", now: 100.1))
        // Still inside the settle window: the send keeps waiting.
        XCTAssertNil(pending.outcome(now: 100.2, childFinished: false, submitted: true, lastOutputAt: 100.1))

        XCTAssertTrue(pending.absorb(fresh: "the answer\n", now: 105))
        let settled = pending.outcome(now: 106, childFinished: false, submitted: true, lastOutputAt: 105)
        XCTAssertEqual(settled?.settled, true)
        XCTAssertEqual(settled?.matched, nil)
        XCTAssertEqual(settled?.timedOut, false)
        XCTAssertEqual(settled?.childExited, false)
    }

    func testPendingSendTimesOutPastDeadline() {
        let pending = RunePendingSend(
            cursor: 0, echo: "echo hello", now: 100, settleMs: 800,
            timeoutMs: 120_000, regex: nil, busyAtSend: false
        )
        let timedOut = pending.outcome(now: 230, childFinished: false, submitted: true, lastOutputAt: 100)
        XCTAssertEqual(timedOut?.settled, false)
        XCTAssertEqual(timedOut?.timedOut, true)
    }

    func testPendingSendSettlesOnChildExit() {
        let pending = RunePendingSend(
            cursor: 0, echo: "echo hello", now: 100, settleMs: 800,
            timeoutMs: 120_000, regex: nil, busyAtSend: false
        )
        let settled = pending.outcome(now: 100.5, childFinished: true, submitted: true, lastOutputAt: 100.1)
        XCTAssertEqual(settled?.settled, true)
        XCTAssertEqual(settled?.childExited, true)
        XCTAssertEqual(settled?.timedOut, false)
    }

    func testPendingSendWaitsWhileRegexDoesNotYetMatch() {
        let regex = try? NSRegularExpression(pattern: "ANSWER")
        let pending = RunePendingSend(
            cursor: 0, echo: "echo hi", now: 0, settleMs: 800,
            timeoutMs: 5000, regex: regex, busyAtSend: false
        )
        XCTAssertTrue(pending.absorb(fresh: "rune-port-ask> ", now: 0.01))
        let waiting = pending.outcome(now: 0.02, childFinished: false, submitted: true, lastOutputAt: 0.01)
        XCTAssertNil(waiting)

        XCTAssertTrue(pending.absorb(fresh: "ANSWER42\n", now: 0.6))
        let matched = pending.outcome(now: 0.7, childFinished: false, submitted: true, lastOutputAt: 0.6)
        XCTAssertEqual(matched?.settled, true)
        XCTAssertEqual(matched?.matched, true)
    }

    // MARK: - Real PTY session (scripted child, printf prompt, send + settle)

    func testRealPtySessionRunDetectsPrintedPrompt() {
        let session = RuneSession(name: "rune-session-prompt-test", command: ["/bin/sh", "-c", "printf 'tob@mac:~$ '"])
        let result = session.run()

        XCTAssertEqual(result.status, .ok)
        XCTAssertEqual(result.effectiveExitCode, 0)
        let clean = result.data?["clean_output"] as? String ?? ""
        XCTAssertTrue(clean.contains("tob@mac:~$"), "clean_output was \(clean)")
        XCTAssertTrue(session.promptDetected, "the last line should read back as a prompt")
    }

    func testRealPtySessionSendSettlesOnChildReply() {
        let session = RuneSession(name: "rune-session-reply-test", command: ["/bin/sh", "-c", "printf 'rune-port-ask> '; read -r answer; printf 'ANSWER:%s' \"$answer\""])
        let launch = session.start()
        XCTAssertEqual(launch.status, .ok)

        let send = session.send(text: "hello")
        XCTAssertEqual(send.status, .ok)

        let reply = send.data ?? [:]
        XCTAssertEqual(reply["settled"] as? Bool, true)
        let output = reply["output"] as? String ?? ""
        XCTAssertTrue(output.contains("ANSWER:hello"), "send output was \(output)")
    }

    func testRealPtySessionSettlesLargeTurnNearQuietBaseline() {
        let session = RuneSession(name: "rune-session-large-test", command: ["/bin/sh", "-c", "read -r line; stty -echo; head -c 2000000 /dev/zero > /tmp/rune-port-big.txt; cat /tmp/rune-port-big.txt; echo ANSWER:$line"])
        let launch = session.start()
        XCTAssertEqual(launch.status, .ok)

        let send = session.send(text: "hello")
        XCTAssertEqual(send.status, .ok)

        let reply = send.data ?? [:]
        XCTAssertEqual(reply["settled"] as? Bool, true)
        let output = reply["output"] as? String ?? ""
        XCTAssertTrue(output.contains("ANSWER:hello"), "large-turn send output was \(output)")
    }

    func testRealPtySessionSettlesWhenChildDoesNotEcho() {
        let session = RuneSession(name: "rune-session-noecho-test", command: ["/bin/sh", "-c", "stty -echo; read -r line; echo ANSWER:$line"])
        let launch = session.start()
        XCTAssertEqual(launch.status, .ok)

        let send = session.send(text: "hello")
        XCTAssertEqual(send.status, .ok)

        let reply = send.data ?? [:]
        XCTAssertEqual(reply["settled"] as? Bool, true)
    }

    func testRealPtySessionSettlesOnLateEchoAfterGrace() {
        let session = RuneSession(name: "rune-session-late-test", command: ["/bin/sh", "-c", "read -r line; sleep 2; printf '%s\\n' \"$line\""])
        let launch = session.start()
        XCTAssertEqual(launch.status, .ok)

        let send = session.send(text: "hello")
        XCTAssertEqual(send.status, .ok)

        let reply = send.data ?? [:]
        XCTAssertEqual(reply["settled"] as? Bool, true)
    }
}
