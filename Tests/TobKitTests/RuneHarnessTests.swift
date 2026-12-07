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

    /// The rune spawn carries a session tag that outlives the owning process: the
    /// conductor asks for the spawn's tag through the spawn options, and the PTY
    /// child carries it as `TOB_SESSION_TAG` in its env (the tag the live-suite
    /// stop step asserts gone after the stops). A spawn that asks for none carries
    /// its deterministic session id as the tag.
    func testRealPtyHarnessSpawnCarriesTheSessionTagIntoTheChildEnv() throws {
        let harness = RuneHarness()
        let taggedFile = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-tag-tagged-\(UUID().uuidString)", isDirectory: false)
        let defaultFile = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-tag-default-\(UUID().uuidString)", isDirectory: false)
        let task = "printenv TOB_SESSION_TAG > \(taggedFile.path)"

        let (taggedSessionID, taggedLaunchHandle) = try harness.spawn(
            name: "rune-harness-tag-explicit",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true, sessionTag: "rune-harness-tag-explicit")
        )
        XCTAssertEqual(taggedSessionID, "rune-harness-tag-explicit")
        let taggedOutcome = try harness.wait(taggedLaunchHandle, timeout: 30)
        XCTAssertEqual(taggedOutcome, .done, "the tagged launch task settled")
        let taggedEnv = try String(contentsOfFile: taggedFile.path, encoding: .utf8)
        XCTAssertEqual(taggedEnv.trimmingCharacters(in: .whitespacesAndNewlines), "rune-harness-tag-explicit", "the PTY child env carries the spawn's asked-for tag as TOB_SESSION_TAG")
        try? FileManager.default.removeItem(at: taggedFile)

        let (defaultSessionID, defaultLaunchHandle) = try harness.spawn(
            name: "rune-harness-tag-default",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertEqual(defaultSessionID, "rune-harness-tag-default")
        let defaultOutcome = try harness.wait(defaultLaunchHandle, timeout: 30)
        XCTAssertEqual(defaultOutcome, .done, "the default-tagged launch task settled")
        let defaultEnv = try String(contentsOfFile: taggedFile.path, encoding: .utf8)
        XCTAssertEqual(defaultEnv.trimmingCharacters(in: .whitespacesAndNewlines), "rune-harness-tag-default", "the PTY child env carries the spawn's default tag (the session id) as TOB_SESSION_TAG")
        try? FileManager.default.removeItem(at: taggedFile)

        try harness.kill(taggedSessionID)
        try harness.kill(defaultSessionID)
    }

    /// The agent-runtime boot wait: a runtime whose TUI prints a boot banner,
    /// goes quiet, and only then reads its input gets the task AFTER boot quiet —
    /// not typed into a booting child (the 2026-12-06 bench's false done). The
    /// fake runtime prints, sleeps past the settle window, then answers, which
    /// under the old immediate delivery would have settled on the banner's quiet.
    func testRealPtyAgentRuntimeLaunchWaitsForBootQuietBeforeDeliveringTheTask() throws {
        let harness = RuneHarness()
        let answerFile = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-boot-\(UUID().uuidString)", isDirectory: false)
        // A fake agent runtime: boot banner, a quiet pause longer than the
        // settle window, then read the typed task and answer through the file.
        let script = """
        #!/bin/sh
        printf 'runtime booting…\\n'
        sleep 2
        printf 'runtime ready\\n'
        IFS= read -r line
        printf 'RUNTIME-ANSWER:%s\\n' "$line" | tee \(answerFile.path)
        sleep 300
        """
        let scriptURL = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-fake-runtime-\(UUID().uuidString).sh")
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", scriptURL.path]
        try chmod.run()
        chmod.waitUntilExit()

        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-boot",
            task: "the launch task text",
            cwd: nil,
            options: HarnessSpawnOptions(background: true, runtime: [scriptURL.path])
        )
        XCTAssertEqual(sessionID, "rune-harness-boot")
        let startedAt = Date()
        let outcome = try harness.wait(launchHandle, timeout: 60)
        // The boot wait must detect quiet as soon as the runtime's boot output
        // settles (~3 s here), not burn its bound: a 30 s-plus elapsed means
        // the wait never saw the boot (qwen4 review of the bench change).
        let elapsed = Date().timeIntervalSince(startedAt)
        XCTAssertLessThan(elapsed, 15, "boot quiet must be detected from the pumped PTY, not by burning the bound (took \(elapsed)s)")
        XCTAssertEqual(outcome, .done, "the launch task delivered after boot quiet settles done: \(outcome)")
        let answer = try String(contentsOfFile: answerFile.path, encoding: .utf8)
        XCTAssertTrue(answer.contains("RUNTIME-ANSWER:the launch task text"), "the runtime read the typed task after its boot, not during it: \(answer)")
        try harness.kill(sessionID)
        try? FileManager.default.removeItem(at: answerFile)
        try? FileManager.default.removeItem(at: scriptURL)
    }

    /// ONE FIX (ci-freeze-diagnostic): the tagged session's exec env is built in
    /// the parent and handed to the child through execve — the parent never
    /// writes the tag onto its own environment (the old setenv-in-parent was the
    /// global parent-side mutation this fix removes), and the child still
    /// carries the tag the spawn asked for.
    func testRealPtyHarnessSpawnBuildsChildEnvInParentAndLeavesParentEnvUntouched() throws {
        let harness = RuneHarness()
        let taggedFile = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-tag-noparent-\(UUID().uuidString)", isDirectory: false)
        let task = "printenv TOB_SESSION_TAG > \(taggedFile.path)"

        let (taggedSessionID, taggedLaunchHandle) = try harness.spawn(
            name: "rune-harness-tag-noparent",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true, sessionTag: "rune-harness-tag-noparent")
        )
        XCTAssertEqual(taggedSessionID, "rune-harness-tag-noparent")
        let taggedOutcome = try harness.wait(taggedLaunchHandle, timeout: 30)
        XCTAssertEqual(taggedOutcome, .done, "the tagged launch task settled")
        let taggedEnv = try String(contentsOfFile: taggedFile.path, encoding: .utf8)
        XCTAssertEqual(taggedEnv.trimmingCharacters(in: .whitespacesAndNewlines), "rune-harness-tag-noparent", "the PTY child env carries the asked-for tag as TOB_SESSION_TAG via the parent-built exec env")
        try? FileManager.default.removeItem(at: taggedFile)

        try harness.kill(taggedSessionID)

        // The parent process itself never carries the tag after the spawn: the
        // child got it through the prepared exec env, not through a parent-side
        // setenv of the global environment.
        XCTAssertNil(getenv("TOB_SESSION_TAG"), "the parent env must not carry the session tag after the spawn")
    }

    /// SHOULD-FIX (ci-freeze-diagnostic): an inherited `TOB_SESSION_TAG` must not
    /// shadow the tag the spawn asks for — the spawn's addition wins, the inherited
    /// key is skipped. Spawn with `TOB_SESSION_TAG=outer` already in the
    /// environment and assert the child sees ONLY the requested tag.
    func testRealPtyHarnessSpawnOverrideWinsOverInheritedTag() throws {
        setenv("TOB_SESSION_TAG", "outer", 1)
        defer { unsetenv("TOB_SESSION_TAG") }

        let harness = RuneHarness()
        let taggedFile = FileManager.default.temporaryDirectory.appendingPathComponent("tob-rune-tag-override-\(UUID().uuidString)", isDirectory: false)
        let task = "printenv TOB_SESSION_TAG > \(taggedFile.path)"

        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-tag-override",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true, sessionTag: "rune-harness-tag-override")
        )
        XCTAssertEqual(sessionID, "rune-harness-tag-override")
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done, "the override launch task settled")
        let taggedEnv = try String(contentsOfFile: taggedFile.path, encoding: .utf8)
        XCTAssertEqual(taggedEnv.trimmingCharacters(in: .whitespacesAndNewlines), "rune-harness-tag-override", "the inherited TOB_SESSION_TAG=outer is overridden by the spawn's requested tag — the child sees only the requested tag")
        try? FileManager.default.removeItem(at: taggedFile)

        try harness.kill(sessionID)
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

    // MARK: REQ-core-42 — conductor-side timeout threading

    /// The conductor-side wait bound: the default is the rune backend's own
    /// default (120 s) when the conductor asks for none, and a requested timeout
    /// is passed through at the requested value — honoured, never capped (the
    /// backend default is the default, not a ceiling).
    func testRuneHarnessWaitTimeoutDefaultsToTheBackendDefaultAndHonoursRequests() {
        XCTAssertEqual(RuneHarness.timeoutMs(for: nil), 120_000)
        XCTAssertEqual(RuneHarness.timeoutMs(for: 30), 30_000)
        XCTAssertEqual(RuneHarness.timeoutMs(for: 900), 900_000)
        XCTAssertEqual(RuneHarness.timeoutMs(for: 300), 300_000, "the conductor-side --timeout 300 reaches the backend bound at 300 s, not the 120 s default")
    }

    /// The conductor-side `--timeout` reaches the rune wait: a launch task that
    /// never settles quiet is bounded by the requested timeout, not by the
    /// backend default.
    func testRealPtyHarnessWaitHonorsTheRequestedTimeout() throws {
        let harness = RuneHarness()
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-timeout",
            task: "while true; do echo tick; sleep 0.1; done",
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let outcome = try harness.wait(launchHandle, timeout: 2)
        guard case .error = outcome else {
            return XCTFail("the never-settling task must answer the conductor's timeout, got \(outcome)")
        }
        try? harness.kill(sessionID)
    }

    /// A turn that settles at ~2 s under a requested `--timeout 300` bound passes:
    /// the conductor-side bound is the ceiling asked for, passed through at the
    /// requested value — the backend honours it, so a turn that settles inside it
    /// answers done instead of being answered by the backend default.
    func testRealPtyHarnessWaitPassesWhenTheTurnSettlesUnderTheRequestedTimeout() throws {
        let harness = RuneHarness()
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-timeout-pass",
            task: "echo rune-harness-settled; sleep 2",
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let outcome = try harness.wait(launchHandle, timeout: 300)
        XCTAssertEqual(outcome, .done, "the turn that settles under the requested --timeout 300 bound passes")
        try? harness.kill(sessionID)
    }

    // MARK: REQ-core-42 — idempotent kill

    /// A second kill on the same session is a no-op success: the first kill
    /// reaped the child through the bounded stop, and a SIGKILL on a reaped pid
    /// must not fail the call.
    func testRuneHarnessKillOnTheSameSessionIsANoOpSuccess() throws {
        let harness = RuneHarness()
        let task = "echo bye"
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-kill-idem",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done)
        try harness.kill(sessionID)
        // The second kill on the same (now reaped) session is a no-op success.
        try harness.kill(sessionID)
        // ... and the backend still answers the reaped session with its typed
        // unknown-session error rather than inventing state.
        XCTAssertThrowsError(try harness.send(sessionID, text: "after-the-kill")) { error in
            guard let harnessError = error as? RuneHarnessError else { return XCTFail("expected the rune backend's typed error, got \(error)") }
            guard case .unknownSession = harnessError else { return XCTFail("expected the rune backend's unknown-session error, got \(harnessError)") }
        }
    }

    // MARK: - respawn after kill (corvid-agent #74 review finding 1)

    /// A respawn of a deterministic session id after a kill must not stay
    /// shadowed by the teardown record of the session it replaces: the second
    /// kill on the fresh child must actually stop the new child, not be a
    /// vacuous no-op while the fresh child keeps running (the tob-owned spawn
    /// name is deterministic: tob-<seat>).
    func testRuneHarnessRespawnAfterKillStopsTheFreshChild() throws {
        let harness = RuneHarness()
        let task = "echo respawn-first; sleep 300"
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-respawn",
            task: task,
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done)
        try harness.kill(sessionID)

        // Respawn the same session id — the tob-owned spawn name is deterministic.
        let (respawnedID, respawnLaunchHandle) = try harness.spawn(
            name: "rune-harness-respawn",
            task: "echo respawn-second; sleep 300",
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        XCTAssertEqual(respawnedID, sessionID)
        let respawnOutcome = try harness.wait(respawnLaunchHandle, timeout: 30)
        XCTAssertEqual(respawnOutcome, .done)

        // The second kill must actually stop the NEW child: the backend tears the
        // fresh session down (drops it from the live set) rather than no-op'ing on
        // the teardown record the first kill left behind.
        try harness.kill(sessionID)
        XCTAssertThrowsError(try harness.read(sessionID)) { error in
            guard let harnessError = error as? RuneHarnessError else { return XCTFail("expected the rune backend's typed error, got \(error)") }
            guard case .unknownSession = harnessError else { return XCTFail("expected the rune backend's unknown-session error, got \(harnessError)") }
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

    // MARK: - rune-backed launch: the agent runtime from the seat's template

    /// A rune-backed spawn resolves the seat's template runtime and launches it
    /// via that argv (the runtime is exec'd directly, with NO task text in the
    /// launch); the task text is then delivered as the session's first send and
    /// settles. The fake agent the template names is a real PTY child, so the
    /// launch really execs the template's argv and the first send genuinely
    /// settles through the ported send-and-settle rules — not a shell wrapping
    /// prose (the live-run bug: `sh -c <prose>` → exit 127 → "session child has
    /// exited").
    func testRealPtyHarnessSpawnLaunchesTheTemplateRuntimeAndSendsTheTask() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-runtime-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        let agentBin = home.appendingPathComponent("fake-agent-bin", isDirectory: true)
        try FileManager.default.createDirectory(at: agentBin, withIntermediateDirectories: true)
        let agentPath = agentBin.appendingPathComponent("fake-agent", isDirectory: false)
        let script = """
        #!/bin/sh
        echo "FAKE-AGENT-READY"
        read -r line
        echo "FAKE-GOT:$line"
        read -r line
        echo "FAKE-GOT:$line"
        """
        try script.write(to: agentPath, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", agentPath.path]
        try chmod.run()
        chmod.waitUntilExit()
        defer { try? FileManager.default.removeItem(at: home) }

        let templatePath = templatesHome.appendingPathComponent("fake-agent.md", isDirectory: false)
        try """
        ---
        name: fake-agent
        description: the fake agent
        command: \(agentPath.path)
        ---
        You are a fake agent.
        """.write(to: templatePath, atomically: true, encoding: .utf8)

        let harness = RuneHarness(templatesHome: templatesHome)
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-runtime",
            task: "hello-fake-agent",
            cwd: nil,
            options: HarnessSpawnOptions(background: true, template: "fake-agent")
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done, "the template-runtime launch task's send settled done through the real PTY child")

        let transcript = try harness.read(sessionID)
        XCTAssertTrue(transcript.text.contains("FAKE-GOT:You are a fake agent."), "the template body reached the runtime as the first send (REQ-core-54): \(transcript.text)")
        XCTAssertTrue(transcript.text.contains("FAKE-GOT:hello-fake-agent"), "the task text reached the template's runtime as the second send: \(transcript.text)")

        try harness.kill(sessionID)
    }

    /// T1 (REQ-core-54): a template-backed rune launch delivers the template
    /// body as the agent's first message and the task as the second — matching
    /// Herdr's template dispatch (the 2026-12-06 bench found the rune launch
    /// skipped the body and ran the bare task, so the seats ran without their
    /// template persona). The fake runtime records the messages in the order
    /// it received them.
    func testRealPtyTemplateLaunchDeliversBodyThenTask() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-body-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        let agentBin = home.appendingPathComponent("fake-agent-bin", isDirectory: true)
        try FileManager.default.createDirectory(at: agentBin, withIntermediateDirectories: true)
        let agentPath = agentBin.appendingPathComponent("fake-agent", isDirectory: false)
        let orderFile = home.appendingPathComponent("order.txt", isDirectory: false)
        // A fake agent runtime: boot banner, then record the messages in the
        // order it receives them (the template body first, the task second) and
        // echo each one (the settle rules settle on the child's output).
        let script = """
        #!/bin/sh
        echo "runtime booting"
        sleep 1
        echo "runtime ready"
        IFS= read -r first
        echo "FIRST:$first" > \(orderFile.path)
        echo "got: $first"
        IFS= read -r second
        echo "SECOND:$second" >> \(orderFile.path)
        echo "got: $second"
        sleep 300
        """
        try script.write(to: agentPath, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", agentPath.path]
        try chmod.run()
        chmod.waitUntilExit()
        defer { try? FileManager.default.removeItem(at: home) }

        let templatePath = templatesHome.appendingPathComponent("body-tpl.md", isDirectory: false)
        try """
        ---
        name: body-tpl
        description: a template with a body
        command: \(agentPath.path)
        ---
        the template body: read the two files and answer
        """.write(to: templatePath, atomically: true, encoding: .utf8)

        let harness = RuneHarness(templatesHome: templatesHome)
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-body",
            task: "the launch task text",
            cwd: nil,
            options: HarnessSpawnOptions(background: true, template: "body-tpl")
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 60)
        XCTAssertEqual(launchOutcome, .done, "the body-then-task launch settled done through the real PTY child")
        let order = try String(contentsOfFile: orderFile.path, encoding: .utf8)
        XCTAssertTrue(order.contains("FIRST:the template body: read the two files and answer"), "the template body was the agent's first message: \(order)")
        XCTAssertTrue(order.contains("SECOND:the launch task text"), "the task was the agent's second message: \(order)")
        try harness.kill(sessionID)
    }

    /// A missing template for a task-bearing launch refuses honestly — naming
    /// the seat and the template — instead of silently launching a shell that
    /// wraps the task prose (the live-run bug: `sh -c <prose>` → exit 127 → the
    /// first send failed with "session child has exited").
    func testRealPtyHarnessRefusesMissingTemplateRuntime() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-missing-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let harness = RuneHarness(templatesHome: templatesHome)
        let seat = SeatsSeat(name: "flint-worker", harness: "rune", template: "no-such-template")
        XCTAssertThrowsError(
            try harness.spawn(
                name: "flint-worker",
                task: "do the thing",
                cwd: nil,
                options: HarnessSpawnOptions(background: true, template: "no-such-template")
            )
        ) { error in
            guard let drivingError = error as? AgentDrivingError else { return XCTFail("expected the honest template refusal, got \(error)") }
            guard case .templateUnresolved(let seat, let template, let reason) = drivingError else { return XCTFail("expected the templateUnresolved refusal, got \(drivingError)") }
            XCTAssertEqual(seat, "flint-worker")
            XCTAssertEqual(template, "no-such-template")
            XCTAssertFalse(reason.isEmpty)
        }
    }

    /// A template without a `command:` line refuses honestly too — the launch
    /// never silently wraps task prose in a shell.
    func testRealPtyHarnessRefusesCommandlessTemplateRuntime() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-commandless-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        let templatePath = templatesHome.appendingPathComponent("commandless.md", isDirectory: false)
        try """
        ---
        name: commandless
        description: a template with no runtime
        ---
        You are a command-less agent.
        """.write(to: templatePath, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: home) }

        let harness = RuneHarness(templatesHome: templatesHome)
        let seat = SeatsSeat(name: "flint-worker", harness: "rune", template: "commandless")
        XCTAssertThrowsError(
            try harness.spawn(
                name: "flint-worker",
                task: "do the thing",
                cwd: nil,
                options: HarnessSpawnOptions(background: true, template: "commandless")
            )
        ) { error in
            guard let drivingError = error as? AgentDrivingError else { return XCTFail("expected the honest template refusal, got \(error)") }
            guard case .templateUnresolved(let seat, let template, let reason) = drivingError else { return XCTFail("expected the templateUnresolved refusal, got \(drivingError)") }
            XCTAssertEqual(seat, "flint-worker")
            XCTAssertEqual(template, "commandless")
            XCTAssertFalse(reason.isEmpty)
        }
    }

    // MARK: - quest-done-follows-evidence: a settled turn is the evidence

    /// The ONE FIX, proven at the harness seam with a REAL PTY child: a fake
    /// agent that answers one line and then idles in a sleep loop (the agent
    /// runtime answers its turn and then idles — the child never exits) settles
    /// its send done through the ported send-and-settle rules, and the
    /// transcript the conductor reads back is then `complete` carrying the
    /// settled answer.
    func testRealPtyHarnessReadAfterASettledTurnIsCompleteAndCarriesTheAnswer() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("rune-harness-settled-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        let agentBin = home.appendingPathComponent("fake-agent-bin", isDirectory: true)
        try FileManager.default.createDirectory(at: agentBin, withIntermediateDirectories: true)
        let agentPath = agentBin.appendingPathComponent("fake-agent", isDirectory: false)
        let script = """
        #!/bin/sh
        echo "FAKE-AGENT-READY"
        read -r line
        echo "FAKE-GOT:$line"
        read -r line
        echo "FAKE-GOT:$line"
        while true; do sleep 1; done
        """
        try script.write(to: agentPath, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", agentPath.path]
        try chmod.run()
        chmod.waitUntilExit()
        defer { try? FileManager.default.removeItem(at: home) }

        let templatePath = templatesHome.appendingPathComponent("fake-agent.md", isDirectory: false)
        try """
        ---
        name: fake-agent
        description: the fake agent
        command: \(agentPath.path)
        ---
        You are a fake agent.
        """.write(to: templatePath, atomically: true, encoding: .utf8)

        let harness = RuneHarness(templatesHome: templatesHome)
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-settled",
            task: "hello-fake-agent",
            cwd: nil,
            options: HarnessSpawnOptions(background: true, template: "fake-agent")
        )
        let launchOutcome = try harness.wait(launchHandle, timeout: 30)
        XCTAssertEqual(launchOutcome, .done, "the fake agent's answering turn settled done through the real PTY child (the answer came back and the agent idled, so the quiet settle closed it)")

        let transcript = try harness.read(sessionID)
        XCTAssertTrue(transcript.complete, "the transcript is complete once the turn settled and the agent idled: \"\(transcript.text)\"")
        XCTAssertFalse(transcript.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "the settled answer came back through the transcript: \"\(transcript.text)\"")
        XCTAssertTrue(transcript.text.contains("FAKE-GOT:hello-fake-agent"), "the settled answer is in the transcript: \"\(transcript.text)\"")

        try harness.kill(sessionID)
    }

    /// A session whose turn never settled — no send was ever made and the child
    /// is still living — keeps answering honestly not-complete: no settled
    /// turn, no invented answer, no verdict.
    func testRealPtyHarnessReadBeforeAnySettledTurnIsNotComplete() throws {
        let harness = RuneHarness()
        let (sessionID, launchHandle) = try harness.spawn(
            name: "rune-harness-unsettled",
            task: "while true; do echo tick; sleep 0.1; done",
            cwd: nil,
            options: HarnessSpawnOptions(background: true)
        )
        let transcript = try harness.read(sessionID)
        XCTAssertFalse(transcript.complete, "no turn of this session ever settled, so the transcript must not claim complete while the child lives: \"\(transcript.text)\"")
        XCTAssertEqual(launchHandle.turn, nil, "the task-bearing launch handle carries no turn of its own")
        try? harness.kill(sessionID)
    }
}
