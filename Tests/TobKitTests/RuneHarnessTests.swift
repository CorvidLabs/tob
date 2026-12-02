import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/**
 Stage-4 port tests for the rune Swift harness backend (`rune-harness-backend`
 change, stage 4): the `RuneHarness` facade over real PTY children — spawn a
 named session, send the launch task, settle, read the transcript, stop and
 clean up.

 No mock servers, no RPC harnesses, no delegate stubs for behavior under test:
 the backend is exercised through the real forkpty path the way the conductor
 calls it (spawn → wait the launch → send → settle → read → stop).
 */
final class RuneHarnessTests: XCTestCase {

    // MARK: - real PTY child through the rune backend facade

    /// Spawn a named session on the local PTY backend, send it the launch task,
    /// settle the launch send, read the transcript back, and stop the session.
    /// The task is a real child that reads a line off the PTY and answers, so
    /// the launch send genuinely settles through the ported send-and-settle
    /// rules (echo grace, quiet settle) against a real forkpty child.
    func testRealPtyHarnessLaunchSendSettlesAndTranscriptIsReadable() throws {
        let harness = RuneHarness()
        let task = "read -r line; printf 'ANSWER:%s' \"$line\""
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-e2e",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertEqual(sessionID, "rune-harness-e2e")

        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done, "the launch task's send settled done through the real PTY child")

        let transcript = try harness.read(sessionID)
        XCTAssertTrue(transcript.text.contains("ANSWER:"), "the answered transcript came back through the harness: \(transcript.text)")

        try harness.kill(sessionID)
    }

    /// A task-less launch (a plain command run) has no turn to wait on: the
    /// honest answer is the typed `.noTurn`, never a settled done.
    func testRealPtyHarnessTasklessLaunchReportsNoTurn() throws {
        let harness = RuneHarness()
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-notask",
            task: "",
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertEqual(sessionID, "rune-harness-notask")
        let launchOutcome = try harness.wait(launchHandle, timeout: 5)
        XCTAssertEqual(launchOutcome, .noTurn)
    }

    /// A turn no tob process ever settled reports the honest `.unobserved` —
    /// never an invented state.
    func testRuneHarnessUnobservedTurnIsHonest() throws {
        let harness = RuneHarness()
        let outcome = try harness.wait(HarnessTurn(session: "rune-harness-never-sent", turn: 4), timeout: 5)
        XCTAssertEqual(outcome, .unobserved)
    }

    /// The backend refuses a send on a session whose child has been torn down
    /// through the harness seam (stop reaps the exited child; teardown drops the
    /// session from the live set): the backend's typed error, never an invented
    /// turn outcome.
    func testRuneHarnessSendOnExitedSessionRefuses() throws {
        let harness = RuneHarness()
        let task = "echo bye"
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-gone",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done)
        try harness.kill(sessionID)
        XCTAssertThrowsError(try harness.send(sessionID, text: "after-the-child-exited")) { error in
            guard let harnessError = error as? RuneHarnessError else {
                return XCTFail("expected the rune backend's typed error, got \(error)")
            }
            guard case .unknownSession = harnessError else {
                return XCTFail("expected the rune backend's unknown-session error, got \(error)")
            }
        }
    }

    // MARK: - witnessed completion (quest-done-follows-evidence, stage 4b)

    /// The quest-done-follows-evidence wiring (stage 4b): a session turn that
    /// settled done through the real PTY child lets the harness mark the work item
    /// done with the settle evidence attached — the settle row carries the session
    /// the settle happened on, when it settled, and the outcome.
    func testRealPtyHarnessWitnessedCompletionAcceptsSettledSettle() throws {
        let harness = RuneHarness()
        let task = "read -r line; printf 'ANSWER:%s' \"$line\""
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-witnessed",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        // The harness performs the launch task's send and witnesses its settle;
        // the settled done is what the work item is marked done with.
        let completion = try harness.witnessedCompletion(session: sessionID, turn: launchHandle, workItem: "q-13-2")
        XCTAssertEqual(completion.session, sessionID)
        XCTAssertEqual(completion.workItem, "q-13-2")
        XCTAssertEqual(completion.outcome, .done)
        XCTAssertNil(completion.turn)
        XCTAssertNotNil(completion.settledAt)

        try harness.kill(sessionID)
    }

    /// A bare claim — a caller saying done without the harness-witnessed settle —
    /// is refused honestly: the backend's typed error, never an invented done.
    func testRealPtyHarnessWitnessedCompletionRefusesBareClaimWithoutSettle() throws {
        let harness = RuneHarness()
        XCTAssertThrowsError(
            try harness.witnessedCompletion(
                session: "rune-harness-unwitnessed",
                turn: HarnessTurn(session: "rune-harness-unwitnessed", turn: 3),
                workItem: "q-13-2"
            )
        ) { error in
            guard let harnessError = error as? RuneHarnessError else { return XCTFail("expected the rune backend's typed error, got \(error)") }
            guard case .unwitnessedCompletion(let workItem, let session, let turn) = harnessError else {
                return XCTFail("expected the rune backend's unwitnessed-completion error, got \(harnessError)")
            }
            XCTAssertEqual(workItem, "q-13-2")
            XCTAssertEqual(session, "rune-harness-unwitnessed")
            XCTAssertEqual(turn, 3)
        }
    }

    // MARK: - caller cwd (the one-checkout-per-issue spawn)

    /// The caller cwd is honored end to end: a task spawned through the real
    /// PTY backend runs in the caller's cwd (the checkout the conductor named),
    /// not in the conducting process's cwd — the one-checkout-per-issue invariant
    /// the harness exists to serve.
    func testRealPtyHarnessSpawnRunsTaskInCallerCwd() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-cwd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try "rune-cwd-marker-ok".write(to: dir.appendingPathComponent("marker.txt"), atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: dir) }

        let harness = RuneHarness()
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-cwd",
            task: "cat marker.txt",
            cwd: dir,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertEqual(sessionID, "rune-harness-cwd")

        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done, "the cwd-scoped task settled done through the real PTY child")

        let transcript = try harness.read(sessionID)
        XCTAssertTrue(transcript.text.contains("rune-cwd-marker-ok"), "the child ran the task in the caller's cwd (cat marker.txt): \(transcript.text)")

        try harness.kill(sessionID)
    }

    /// A cwd the child cannot enter fails the launch honestly instead of letting
    /// the task run in the conductor's cwd: the child refuses to chdir, the
    /// in-flight launch send settles on the child exit, and the backend answers
    /// the typed error.
    func testRealPtyHarnessSpawnRefusesUnusableCwd() throws {
        let harness = RuneHarness()
        let badDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-bad-cwd-\(UUID().uuidString)", isDirectory: true)
        // The directory is deliberately absent, so the child cannot enter it.
        defer { try? FileManager.default.removeItem(at: badDir) }

        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-badcwd",
            task: "echo should-not-run",
            cwd: badDir,
            options: HarnessSpawnOptions(background: true)
        )

        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .error("turn exited with code 127"), "the unusable cwd failed the launch honestly, through the typed child-exit error")

        try? harness.kill(sessionID)
    }
}
