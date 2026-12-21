import ArgumentParser
import Dispatch
import XCTest
@testable import TobKit
@testable import tob
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/**
 The q-14-2 native verbs (TOB-15): the seat observation/control verbs
 (`agent read|wait|interrupt|rm`), the addressed report channel
 (`agent send --address`), the task family (`task run|read|wait|stop|rm`) and
 the `agents --json/--all` view — each driven through the REAL command handler
 against a FAKE `hc` executable (a bash script recording its argv and answering
 canned JSON, the HarnessFakeHcTests pattern), so the parse, the backend hop,
 the settle mapping and the exit codes are all proven on the real path.
 XP keying (TOB-10 / q-14-2 step 4) is pinned off the parse: the paying verbs
 key `usage:<verb>:<target>` and the reads never pay.
 */
final class NativeVerbsTests: XCTestCase {

    // MARK: - fixtures

    private var root: URL!
    private var scriptURL: URL!
    private var argsFileURL: URL!
    private var seatsURL: URL!
    private var homeURL: URL!
    private var ledgerURL: URL!
    private var savedEnv: [String: String?] = [:]

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-native-verbs-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        scriptURL = root.appendingPathComponent("fake-hc.sh", isDirectory: false)
        try fakeHcScript.write(to: scriptURL, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", scriptURL.path]
        // The child never inherits the suite's stdio pipes (the Linux CI exit
        // wedge: a child holding the CI pipe write-ends past the suite).
        chmod.standardOutput = FileHandle.nullDevice
        chmod.standardError = FileHandle.nullDevice
        try chmod.run()
        chmod.waitUntilExit()

        argsFileURL = root.appendingPathComponent("fake-hc-args.log", isDirectory: false)
        seatsURL = root.appendingPathComponent("tob.toml", isDirectory: false)
        homeURL = root.appendingPathComponent("home", isDirectory: true)
        ledgerURL = root.appendingPathComponent("ledger", isDirectory: true)
        try FileManager.default.createDirectory(at: homeURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: ledgerURL, withIntermediateDirectories: true)

        setEnv("FAKE_HC_ARGS_FILE", argsFileURL.path)
        setEnv("FAKE_HC_MODE", "ok")
        setEnv("TOB_HC", scriptURL.path)
        setEnv("TOB_LEDGER", ledgerURL.path)
    }

    override func tearDownWithError() throws {
        for (key, value) in savedEnv {
            if let value { setenv(key, value, 1) } else { unsetenv(key) }
        }
        savedEnv = [:]
        try? FileManager.default.removeItem(at: root)
    }

    private func setEnv(_ key: String, _ value: String?) {
        if savedEnv[key] == nil { savedEnv[key] = ProcessInfo.processInfo.environment[key] }
        if let value { setenv(key, value, 1) } else { unsetenv(key) }
    }

    /// The seats file: one herdr-bound seat and one rune-bound seat.
    private func writeSeats(extra: String = "") throws {
        var toml = """
        [seats.flint]
        template = "flint-worker"
        harness = "herdr"

        [seats.runie]
        template = "runie-worker"
        harness = "rune"
        """
        if !extra.isEmpty { toml += "\n" + extra }
        try toml.write(to: seatsURL, atomically: true, encoding: .utf8)
        setEnv("TOB_SEATS", seatsURL.path)
        setEnv("HOME", homeURL.path)
    }

    /// The fake `hc`: records every argv line, answers canned JSON per
    /// `FAKE_HC_MODE` (ok / exit3 / hang / idle / notfound / wait-fail /
    /// interrupt-still / ls-empty / ls-fail / ls-live-build1 /
    /// ls-blocked-build1 / ls-idle-build1 / ls-finished-build1 /
    /// finished-only / finished-rm-notfound). The shapes are the
    /// live hc captures of 2026-12-16 (the idle and not_found shapes are the
    /// documented hc error/status contract — REVIEW-q142 F4/F5; the
    /// blocked/idle/finished ls states are hc's alive-and-settled vocabulary
    /// — review of d5f64e8, G2).
    private var fakeHcScript: String {
        """
        #!/bin/bash
        echo "$@" >> "$FAKE_HC_ARGS_FILE"
        cmd="$1"
        case "$cmd" in
          ls)
            if [ "$FAKE_HC_MODE" = "ls-fail" ]; then
              echo '{"error":{"kind":"usage","message":"hc ls failed"}}' >&2
              exit 2
            fi
            if [[ "$*" == *"--all"* ]]; then
              if [ "$FAKE_HC_MODE" = "finished-only" ] || [ "$FAKE_HC_MODE" = "finished-rm-notfound" ]; then
                printf '{"terminals":[{"address":"t9g","state":"finished","name":"tob-flint","template":null}],"hidden_finished":0}\\n'
              else
                printf '{"terminals":[{"address":"t9f","state":"live","name":"tob-flint","template":null},{"address":"t9g","state":"finished","name":"tob-flint","template":null}],"hidden_finished":0}\\n'
              fi
            elif [ "$FAKE_HC_MODE" = "ls-empty" ]; then
              printf '{"terminals":[],"hidden_finished":0}\\n'
            elif [ "$FAKE_HC_MODE" = "ls-live-build1" ]; then
              printf '{"terminals":[{"address":"t9f","state":"live","name":"build1","template":null}],"hidden_finished":0}\\n'
            elif [ "$FAKE_HC_MODE" = "ls-blocked-build1" ]; then
              printf '{"terminals":[{"address":"t9f","state":"blocked","name":"build1","template":null}],"hidden_finished":0}\\n'
            elif [ "$FAKE_HC_MODE" = "ls-idle-build1" ]; then
              printf '{"terminals":[{"address":"t9f","state":"idle","name":"build1","template":null}],"hidden_finished":0}\\n'
            elif [ "$FAKE_HC_MODE" = "ls-finished-build1" ]; then
              printf '{"terminals":[{"address":"t9f","state":"finished","name":"build1","template":null}],"hidden_finished":0}\\n'
            else
              printf '{"terminals":[{"address":"t9f","state":"live","name":"tob-flint","template":null}],"hidden_finished":0}\\n'
            fi
            ;;
          run)
            printf '{"address":"t9f","state":"working","exit_code":0,"first_message":{"sent":true,"started":true,"turn":3,"reason":null}}\\n'
            ;;
          send)
            printf '{"started":true,"status":"done","turn":3,"wait":{"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":3}}\\n'
            ;;
          wait)
            case "$FAKE_HC_MODE" in
              exit3) printf '{"children":[],"ended":true,"exit_code":3,"reason":"exit","status":null,"turn":3}\\n' ;;
              hang) printf '{"children":[],"ended":false,"exit_code":null,"reason":"timeout","status":null,"turn":3}\\n' ;;
              idle) printf '{"children":[],"ended":true,"exit_code":null,"reason":"status","status":"idle","turn":3}\\n' ;;
              wait-fail) echo '{"error":{"kind":"usage","message":"hc wait failed"}}' >&2; exit 2 ;;
              notfound) echo '{"error":{"kind":"not_found","message":"no such terminal","hint":null}}' >&2; exit 3 ;;
              *) printf '{"children":[],"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":3}\\n' ;;
            esac
            ;;
          read)
            if [ "$FAKE_HC_MODE" = "notfound" ]; then echo '{"error":{"kind":"not_found","message":"no such terminal","hint":null}}' >&2; exit 3; fi
            printf '{"complete":true,"how":"screen","text":"PASS — all fixes verified.","why":null}\\n' ;;
          get) printf '{"address":"t9f","state":"done","status":{"state":"done"},"name":"tob-flint","template":null,"turn":3}\\n' ;;
          interrupt)
            if [ "$FAKE_HC_MODE" = "notfound" ]; then echo '{"error":{"kind":"not_found","message":"no such terminal","hint":null}}' >&2; exit 3; fi
            if [ "$FAKE_HC_MODE" = "interrupt-still" ]; then
              printf '{"outcome":"still_working","key":"ctrl+c"}\\n'
            else
              printf '{"outcome":"stopped","key":"esc"}\\n'
            fi
            ;;
          rm)
            if [ "$FAKE_HC_MODE" = "notfound" ] || [ "$FAKE_HC_MODE" = "finished-rm-notfound" ]; then echo '{"error":{"kind":"not_found","message":"no such terminal","hint":null}}' >&2; exit 3; fi
            printf '{"removed":"t9f"}\\n' ;;
          kill)
            if [ "$FAKE_HC_MODE" = "notfound" ]; then echo '{"error":{"kind":"not_found","message":"no such terminal","hint":null}}' >&2; exit 3; fi
            printf '{"stopped":true}\\n' ;;
          *) printf '{"error":{"kind":"unknown","message":"unknown command"}}' >&2; exit 3 ;;
        esac
        exit 0
        """
    }

    private func argsLog() -> String {
        (try? String(contentsOf: argsFileURL, encoding: .utf8)) ?? ""
    }

    private func setMode(_ mode: String) { setEnv("FAKE_HC_MODE", mode) }

    // MARK: - capture

    /// Run a parsed command the way the real entry point does: the parse
    /// returns the `ParsableCommand` base type, and an async command's `run`
    /// only dispatches through the `AsyncParsableCommand` witness — calling
    /// `.run()` on the base type would hit ArgumentParser's default
    /// (CleanExit.helpRequest), which is not the command's behavior.
    private func runParsed(_ command: ParsableCommand) async throws {
        if var asyncCommand = command as? AsyncParsableCommand {
            try await asyncCommand.run()
        } else {
            var syncCommand = command
            try syncCommand.run()
        }
    }

    private struct Captured {
        var stdout = ""
        var stderr = ""
        var error: Error?
        var exitCode: Int32? {
            if let code = error as? ExitCode { return code.rawValue }
            return error == nil ? 0 : nil
        }
    }

    private func capture(_ body: () async throws -> Void) async -> Captured {
        var outPipe = [Int32](arrayLiteral: -1, -1)
        var errPipe = [Int32](arrayLiteral: -1, -1)
        precondition(pipe(&outPipe) == 0 && pipe(&errPipe) == 0, "could not create the capture pipes")
        let savedOut = dup(STDOUT_FILENO)
        let savedErr = dup(STDERR_FILENO)
        precondition(dup2(outPipe[1], STDOUT_FILENO) >= 0 && dup2(errPipe[1], STDERR_FILENO) >= 0, "could not redirect the streams")
        var captured = Captured()
        do {
            try await body()
        } catch {
            captured.error = error
        }
        // print() is block-buffered onto a pipe: flush both streams into the
        // pipes BEFORE the fds are restored, or every printed line is lost.
        flushStandardOut()
        flushStandardError()
        dup2(savedOut, STDOUT_FILENO)
        dup2(savedErr, STDERR_FILENO)
        close(savedOut)
        close(savedErr)
        close(outPipe[1])
        close(errPipe[1])
        captured.stdout = String(decoding: FileHandle(fileDescriptor: outPipe[0], closeOnDealloc: false).readDataToEndOfFile(), as: UTF8.self)
        captured.stderr = String(decoding: FileHandle(fileDescriptor: errPipe[0], closeOnDealloc: false).readDataToEndOfFile(), as: UTF8.self)
        close(outPipe[0])
        close(errPipe[0])
        return captured
    }

    // MARK: - agent read

    func testAgentReadPrintsTheSeatTerminalThroughTheBackend() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "read"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "the read must succeed: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("PASS — all fixes verified."), "the transcript rides stdout: \(captured.stdout)")
        XCTAssertTrue(argsLog().contains("read t9f --json"), "the seat's live terminal is read by address: \(argsLog())")
    }

    func testAgentReadLinesFlagRidesThroughToHc() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "read", "--lines", "40"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        XCTAssertTrue(argsLog().contains("read t9f --json --lines 40"), "the history bound rides to hc: \(argsLog())")
    }

    func testAgentReadWithoutALiveSessionRefusesPlains() async throws {
        try writeSeats()
        setMode("ls-empty")
        var command = try Agent.parseAsRoot(["flint", "read"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("has no live session"), "the refusal names the missing session: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("tob harness run flint"), "the refusal names the launch that answers: \(captured.stderr)")
    }

    // MARK: - agent wait

    func testAgentWaitSettlesDone() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "wait"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "a settled done exits 0: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("t9f done"), "the settle report names the session: \(captured.stdout)")
        XCTAssertTrue(argsLog().contains("wait t9f --json"), "the session-level wait is hc wait: \(argsLog())")
    }

    func testAgentWaitNonZeroExitIsTheHonestError() async throws {
        try writeSeats()
        setMode("exit3")
        var command = try Agent.parseAsRoot(["flint", "wait"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1, "a non-zero settle is an error, never a silent done")
        XCTAssertTrue(captured.stdout.contains("exited with code 3"), "the honest error carries the code: \(captured.stdout)")
    }

    func testAgentWaitUnsettledIsTheHonest124() async throws {
        try writeSeats()
        setMode("hang")
        var command = try Agent.parseAsRoot(["flint", "wait", "--timeout", "2"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 124, "hc's own convention: the wait bound fired, the session is still there")
        XCTAssertTrue(captured.stdout.contains("still working after 2s"), "the timeout says for how long: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("tob agent flint wait"), "the refusal-free next step is named")
    }

    // MARK: - agent interrupt

    func testAgentInterruptPressesTheStopKeyAndReportsIt() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "interrupt", "--timeout", "5"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        XCTAssertTrue(captured.stdout.contains("interrupt t9f: stopped (esc pressed)"), "the outcome and the key are reported: \(captured.stdout)")
        XCTAssertTrue(argsLog().contains("interrupt t9f --json --timeout 5"), "the stop key press is hc interrupt: \(argsLog())")
    }

    func testAgentInterruptThatDidNotStopIsExitOne() async throws {
        try writeSeats()
        setMode("interrupt-still")
        var command = try Agent.parseAsRoot(["flint", "interrupt"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("did not stop"), "the honest failure says the turn did not stop: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("still_working"), "hc's own outcome word rides through")
    }

    // MARK: - agent rm

    func testAgentRmRefusesALiveSessionAndRemovesNothing() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "rm"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("still has a live session"), "the refusal names the live session: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("tob agent flint stop"), "the refusal names the teardown that answers")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("rm ") }, "a live terminal is never removed: \(argsLog())")
    }

    func testAgentRmRemovesTheFinishedTerminal() async throws {
        try writeSeats()
        setMode("finished-only")
        var command = try Agent.parseAsRoot(["flint", "rm"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        XCTAssertTrue(captured.stdout.contains("removed t9g"), "the finished terminal is removed: \(captured.stdout)")
        XCTAssertTrue(argsLog().contains("rm t9g --json"), "the removal is hc rm: \(argsLog())")
        XCTAssertFalse(argsLog().contains("rm t9f"), "the LIVE terminal is untouched: \(argsLog())")
    }

    // MARK: - rune-seat session control refusals

    func testRuneSeatSessionControlRefusesNamingTheDaemonSurface() async throws {
        try writeSeats()
        for (verb, expected) in [
            ("wait", "tob daemon rune status"),
            ("interrupt", "tob daemon rune stop"),
            ("rm", "reaped by the daemon"),
        ] {
            var command = try Agent.parseAsRoot(["runie", verb])
            let captured = await capture { try await runParsed(command) }
            XCTAssertEqual(captured.exitCode, 1, "\(verb) must refuse")
            XCTAssertTrue(captured.stderr.contains("rune-bound"), "\(verb): the refusal says why: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains(expected), "\(verb): the refusal names the daemon surface that answers: \(captured.stderr)")
        }
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("wait") || $0.hasPrefix("interrupt") || $0.hasPrefix("rm") }, "no backend call is made for a refused verb: \(argsLog())")
    }

    func testAgentReadRuneSeatWithoutDaemonRefusesNamingTheSocket() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["runie", "read"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("daemon-owned"), "the refusal explains the ownership: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("tob daemon run"), "the refusal names what starts the daemon")
        XCTAssertTrue(captured.stderr.contains(homeURL.path), "the refusal names the socket it looked for")
    }

    // MARK: - addressed send (the report channel)

    func testAgentSendAddressRoutesToTheNamedTerminal() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["flint", "send", "--address", "t9f", "the report"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "the addressed send settles: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("t9f done"), "the report lands on the named terminal: \(captured.stdout)")
        XCTAssertTrue(argsLog().contains("send t9f the report"), "the send goes to the address, not a spawn: \(argsLog())")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "the addressed send never spawns a duplicate: \(argsLog())")
    }

    func testAgentSendAddressOnARuneSeatWithoutDaemonRefuses() async throws {
        try writeSeats()
        var command = try Agent.parseAsRoot(["runie", "send", "--address", "t9f", "the report"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("daemon"), "the rune refusal names the daemon: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("tob daemon run"), "the rune refusal names what starts the daemon: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("send ") }, "nothing is sent into a void: \(argsLog())")
    }

    // MARK: - task run

    func testTaskRunBackgroundSpawnsAndPrintsTheNextSteps() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        var command = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build", "echo", "hi"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        XCTAssertTrue(captured.stdout.contains("build started (t9f)"), "the session is named: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("tob task read build"), "the next step is named: \(captured.stdout)")
        let runLine = argsLog().components(separatedBy: "\n").first { $0.hasPrefix("run ") } ?? ""
        XCTAssertTrue(runLine.contains("--bg"), "the task starts detached: \(runLine)")
        XCTAssertTrue(runLine.contains("--name build"), "the name rides to hc: \(runLine)")
        XCTAssertTrue(runLine.hasSuffix("echo hi"), "the command runs raw: \(runLine)")
    }

    func testTaskRunForegroundWaitsAndPassesTheExitCodeThrough() async throws {
        try writeSeats()
        setMode("exit3")
        let checkout = try makeCheckout()
        var command = try TaskRun.parseAsRoot(["--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 3, "the command's own exit code passes through (hc exec's convention)")
        XCTAssertTrue(captured.stdout.contains("PASS — all fixes verified."), "the command's output rides with the report: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("exited with code 3"), "the honest line says the code: \(captured.stdout)")
        XCTAssertTrue(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("wait t9f") }, "the foreground run waits the session: \(argsLog())")
    }

    func testTaskRunForegroundTimeoutIsTheHonest124() async throws {
        try writeSeats()
        setMode("hang")
        let checkout = try makeCheckout()
        var command = try TaskRun.parseAsRoot(["--timeout", "2", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 124, "the task is still running — hc's own convention")
        XCTAssertTrue(captured.stdout.contains("still running"), "the honest timeout says so: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("tob task wait build"), "the task is named for the next wait")
    }

    func testTaskRunWithoutACommandRefuses() async throws {
        try writeSeats()
        var command = try TaskRun.parseAsRoot([])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("no command given"), "the empty command refuses plainly: \(captured.stderr)")
    }

    func testTaskRunRmFlagRidesThroughToHcRun() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        var command = try TaskRun.parseAsRoot(["--bg", "--rm", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        let runLine = argsLog().components(separatedBy: "\n").first { $0.hasPrefix("run ") } ?? ""
        XCTAssertTrue(runLine.contains("--rm"), "the --rm rides to hc run: \(runLine)")
    }

    // MARK: - task run: the cap and the writer guard (like `harness run`)

    func testTaskRunRefusesAtTheLiveAgentCap() async throws {
        // The cap's own reach (FR-2): the daemon source ANSWERS (a fake rune
        // socket serving one live session), herdr answers (no terminals), the
        // cap is 1 — the run refuses at the cap and spawns nothing. The socket
        // lives under a short /tmp home: the sun_path bound is 103 bytes.
        try writeSeats(extra: """
        [agents]
        max_live = 1
        """)
        let shortHome = URL(fileURLWithPath: "/tmp/nv-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(at: shortHome, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        setEnv("HOME", shortHome.path)
        setMode("ls-empty")
        let socketPath = shortHome.appendingPathComponent(".local/state/tob/daemon-rune.sock").path
        let responder = try startFakeDaemon(socketPath: socketPath, sessionsJSON: "[{\"name\":\"q14-fake\",\"state\":\"live\",\"idle\":true}]")
        defer {
            terminateAndReap(responder)
            try? FileManager.default.removeItem(at: shortHome)
        }
        var command = try TaskRun.parseAsRoot(["--bg", "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("task run refused:"), "the refusal wears the family's prefix: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("live-agent cap reached: 1 of 1"), "the cap refusal names the count: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns at the cap: \(argsLog())")
    }

    /// Stop a spawned test child and REAP it: SIGTERM to the pid, a raw
    /// bounded `waitpid(WNOHANG)` reap loop with an unconditional SIGKILL
    /// backstop at 5 s. A child left running or unreaped after the suite
    /// holds its inherited stdio fds — on Linux the CI pipe write-ends — and
    /// swift-test can wedge in its exit-time stdio teardown (the PR #158
    /// Linux failure: five orphan python3 daemons, the process SIGKILLed at
    /// 15 minutes after all 908 tests had passed).
    ///
    /// Two Foundation traps this helper is built around, both sampled live:
    /// 1. It NEVER polls `isRunning`: that polls waitpid(WNOHANG), which can
    ///    REAP the child — and a wait after someone else reaped it never gets
    ///    the exit notification (the comfyui drain-thread wedge).
    /// 2. It NEVER calls `waitUntilExit`: its runloop-based exit event can be
    ///    MISSED when the child dies just before the call, and the wait then
    ///    parks forever (sampled: a defer sat in NSConcreteTask waitUntilExit
    ///    for minutes while the child was long dead and reaped). `waitpid`
    ///    polls the kernel's child state directly: it cannot miss, and the
    ///    loop is bounded, so it cannot hang.
    private func terminateAndReap(_ process: Process) {
        let pid = process.processIdentifier
        guard pid > 0 else { return } // never launched: nothing to reap
        _ = kill(pid, SIGTERM)
        let killAt = Date().addingTimeInterval(5)
        let deadline = Date().addingTimeInterval(10)
        var status: Int32 = 0
        var escalated = false
        while Date() < deadline {
            let result = waitpid(pid, &status, WNOHANG)
            if result == pid { return } // reaped by us: no orphan, no zombie
            if result == -1 && errno != EINTR { return } // reaped elsewhere (ECHILD)
            if !escalated && Date() >= killAt {
                _ = kill(pid, SIGKILL) // unconditional: ESRCH on a dead pid is fine
                escalated = true
            }
            usleep(20_000)
        }
        // The bound elapsed: last-resort SIGKILL, never park on the child.
        _ = kill(pid, SIGKILL)
    }

    /// The hygiene the fake-daemon defers rely on, proven on the real path:
    /// after the reap the child's pid names NOTHING — not running, not even
    /// a zombie (a zombie still answers `kill(pid, 0)`; only a reap gives
    /// ESRCH). Without the reap this fails: the bare `terminate()` the old
    /// defers used leaves the child dead-but-unreaped or still alive.
    func testTerminateAndReapLeavesNoOrphanChild() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["30"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        let pid = process.processIdentifier
        XCTAssertTrue(process.isRunning, "the child is up before the reap")
        terminateAndReap(process)
        // The pid check comes FIRST: a zombie still answers kill(pid, 0), and
        // an isRunning poll could reap the zombie itself and mask a missing
        // waitUntilExit. Only a full reap leaves the pid naming nothing.
        XCTAssertEqual(kill(pid, 0), -1, "no orphan, no zombie — the child is fully reaped, its stdio fds closed")
        XCTAssertFalse(process.isRunning, "the child is reaped, not left running")
    }

    /// A fake daemon rune socket: a python3 responder (the SelfUpdateTests
    /// precedent) answering the seam's ops off the request line — `status`
    /// with the canned status list, `ls` with the canned session wires, `send`
    /// settling the turn it was given, `wait` answering `.done`, `read` and
    /// `kill` plainly. The wire is newline-delimited JSON. Returns the
    /// responder process so the test terminates it.
    private func startFakeDaemon(socketPath: String, sessionsJSON: String, sessionsWireJSON: String = "[]") throws -> Process {
        let script = """
        import socket, sys, json, os
        path = sys.argv[1]
        statuses = json.loads(sys.argv[2])
        wires = json.loads(sys.argv[3]) if len(sys.argv) > 3 else []
        os.makedirs(os.path.dirname(path), exist_ok=True)
        try: os.unlink(path)
        except OSError: pass
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.bind(path)
        s.listen(8)
        while True:
            try:
                conn, _ = s.accept()
            except OSError:
                break
            try:
                data = conn.recv(65536)
                try:
                    req = json.loads(data.decode() or "{}")
                except ValueError:
                    req = {}
                op = req.get("op")
                if op == "status":
                    resp = {"ok": True, "statuses": statuses}
                elif op == "ls":
                    resp = {"ok": True, "sessions": wires}
                elif op == "send":
                    resp = {"ok": True, "session": req.get("session"), "turnSession": req.get("session"), "turnNumber": 1}
                elif op == "wait":
                    resp = {"ok": True, "outcome": {"kind": "done"}}
                elif op == "read":
                    resp = {"ok": True, "transcriptSession": req.get("session"), "transcriptText": "PASS — all fixes verified.", "transcriptComplete": True, "transcriptHow": "screen"}
                elif op == "kill":
                    resp = {"ok": True, "session": req.get("session")}
                else:
                    resp = {"ok": True}
                conn.sendall(json.dumps(resp).encode() + b"\\n")
            except OSError:
                pass
            finally:
                try: conn.close()
                except OSError: pass
        """
        let scriptURL = root.appendingPathComponent("fake-daemon.py", isDirectory: false)
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["python3", scriptURL.path, socketPath, sessionsJSON, sessionsWireJSON]
        // The responder talks only over the socket: it must never inherit the
        // suite's stdio pipes, or a leaked child holds the CI pipe write-ends
        // open after the suite (the PR #158 Linux exit wedge).
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        let deadline = Date().addingTimeInterval(10)
        while !FileManager.default.fileExists(atPath: socketPath) {
            if Date() > deadline {
                terminateAndReap(process)
                throw NSError(domain: "NativeVerbsTests", code: 1, userInfo: [NSLocalizedDescriptionKey: "the fake daemon never bound \(socketPath)"])
            }
            usleep(50_000)
        }
        return process
    }

    /// A real git checkout for the guard tests (the guard probes the git dir).
    private func makeCheckout() throws -> URL {
        let checkout = root.appendingPathComponent("checkout-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(at: checkout, withIntermediateDirectories: true)
        let initResult = try Shell.run("git", arguments: ["init", "-q"], currentDirectory: checkout,
                                       environment: ProcessInfo.processInfo.environment, timeout: 15)
        XCTAssertEqual(initResult.exitCode, 0, "git init failed: \(initResult.standardError)")
        return checkout
    }

    /// The checkout's holder-record directory (the guard's rendezvous point).
    private func holdersDirectory(of checkout: URL) throws -> URL {
        guard let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: ProcessInfo.processInfo.environment) else {
            throw NSError(domain: "NativeVerbsTests", code: 2, userInfo: [NSLocalizedDescriptionKey: "the test checkout has no git dir"])
        }
        return gitDir.appendingPathComponent("tob-writers", isDirectory: true)
    }

    /// Hold the checkout with a foreign live writer: a record naming pid 1
    /// (always alive, no boot id to prune it) with a foreign cwd.
    private func holdCheckoutWithAForeignWriter(_ checkout: URL) throws {
        let holders = try holdersDirectory(of: checkout)
        try FileManager.default.createDirectory(at: holders, withIntermediateDirectories: true)
        let record = GitWriterGuard.Holder(pid: 1, cwd: "/some/other/worktree", recordedAt: Date(), bootID: nil)
        let recordEncoder = JSONEncoder()
        recordEncoder.dateEncodingStrategy = .iso8601
        try recordEncoder.encode(record).write(to: holders.appendingPathComponent("1.json"))
    }

    /// A short /tmp home for the fake daemon socket (the sun_path bound is
    /// 103 bytes) plus the bound responder; the caller terminates the
    /// responder and removes the home.
    private func startDaemonAtShortHome(sessionsJSON: String) throws -> (Process, URL) {
        let shortHome = URL(fileURLWithPath: "/tmp/nv-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(at: shortHome, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        setEnv("HOME", shortHome.path)
        let socketPath = shortHome.appendingPathComponent(".local/state/tob/daemon-rune.sock").path
        let responder = try startFakeDaemon(socketPath: socketPath, sessionsJSON: sessionsJSON)
        return (responder, shortHome)
    }

    func testTaskRunFailsClosedWhenTheLiveCountIsUnknown() async throws {
        try writeSeats(extra: """
        [agents]
        max_live = 1
        """)
        setMode("ls-fail")
        var command = try TaskRun.parseAsRoot(["--bg", "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1, "an unknown live count must not let the run slip past")
        XCTAssertTrue(captured.stderr.contains("live count is unknown"), "the fail-closed refusal says why: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns on an unknown count: \(argsLog())")
    }

    func testTaskRunRefusesAHeldCheckout() async throws {
        try writeSeats()
        // A real git checkout (the guard probes the git dir) held by another
        // live writer.
        let checkout = try makeCheckout()
        try holdCheckoutWithAForeignWriter(checkout)

        var command = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("task run refused:"), "the guard refusal wears the family's prefix: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("own worktree"), "the refusal tells the caller the fix: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns into a held checkout: \(argsLog())")
    }

    // MARK: - task run: the session hold (REVIEW-q142 F1)

    func testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        // The first task spawns in the background and holds the checkout.
        var first = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build1", "cargo", "test"])
        let firstCaptured = await capture { try await runParsed(first) }
        XCTAssertNil(firstCaptured.error, "the first task spawns: \(firstCaptured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(firstCaptured.stdout.contains("build1 started (t9f)"), firstCaptured.stdout)

        // The hold survives the launcher (F1): it is recorded under the
        // session's name, and the launcher's pid record is gone — the record
        // a pid-keyed guard would prune the moment the command returned.
        let records = (try? FileManager.default.contentsOfDirectory(atPath: holdersDirectory(of: checkout).path)) ?? []
        XCTAssertTrue(records.contains("session-build1.json"), "the hold is keyed by the session, not the pid: \(records)")
        XCTAssertFalse(records.contains { $0.hasPrefix("\(ProcessInfo.processInfo.processIdentifier).json") }, "the launcher's pid record is relabelled away: \(records)")

        // The second run into the same checkout: hc ls says build1 is still
        // live, so the hold stands — refuse, and spawn nothing.
        setMode("ls-live-build1")
        var second = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build2", "cargo", "test"])
        let secondCaptured = await capture { try await runParsed(second) }
        XCTAssertEqual(secondCaptured.exitCode, 1)
        XCTAssertTrue(secondCaptured.stderr.contains("task run refused:"), secondCaptured.stderr)
        XCTAssertTrue(secondCaptured.stderr.contains("held by live task session 'build1'"), "the refusal names the holding session: \(secondCaptured.stderr)")
        XCTAssertTrue(secondCaptured.stderr.contains("tob task stop"), "the refusal names the teardown that answers: \(secondCaptured.stderr)")
        let runLines = argsLog().components(separatedBy: "\n").filter { $0.hasPrefix("run ") }
        XCTAssertEqual(runLines.count, 1, "only the first task spawned: \(argsLog())")
    }

    func testAForegroundTimeoutHoldsTheCheckoutAndTheNextRunPrunesItOnceTheSessionIsGone() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        // The wait bound fires: the task is still running, so the hold rides
        // on the session (F1 — the old code released the record here while
        // the command kept writing) and the run exits the honest 124.
        setMode("hang")
        var first = try TaskRun.parseAsRoot(["--timeout", "2", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let firstCaptured = await capture { try await runParsed(first) }
        XCTAssertEqual(firstCaptured.exitCode, 124)
        let holdersPath = try holdersDirectory(of: checkout).path
        var records = (try? FileManager.default.contentsOfDirectory(atPath: holdersPath)) ?? []
        XCTAssertTrue(records.contains("session-build.json"), "the still-running task holds the checkout under its session: \(records)")

        // The session settled/exited (hc ls shows nothing live): the next run
        // into the checkout prunes the settled hold and proceeds.
        setMode("ls-empty")
        var second = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build2", "cargo", "test"])
        let secondCaptured = await capture { try await runParsed(second) }
        XCTAssertNil(secondCaptured.error, "a settled hold must not refuse the next run: \(secondCaptured.error.map { String(describing: $0) } ?? "")")
        records = (try? FileManager.default.contentsOfDirectory(atPath: holdersPath)) ?? []
        XCTAssertFalse(records.contains("session-build.json"), "the settled hold was pruned: \(records)")
        XCTAssertTrue(records.contains("session-build2.json"), "the new background task holds under its own session: \(records)")
    }

    // MARK: - hold liveness (review of d5f64e8: G1-G4)

    /// G1: the 6h elapsed-time staleness backstop must not expire a session
    /// hold — its liveness is the backend's answer, and a long `--bg` task
    /// outliving the bound is normal. Pid-record expiry is unchanged.
    func testSessionHoldsDoNotExpireByTheElapsedStalenessBackstop() throws {
        let checkout = try makeCheckout()
        let holdersDir = try holdersDirectory(of: checkout)
        try FileManager.default.createDirectory(at: holdersDir, withIntermediateDirectories: true)
        let old = Date().addingTimeInterval(-(GitWriterGuard.staleAfter + 3600))
        let stamp = ISO8601DateFormatter().string(from: old)
        let sessionRecord: [String: Any] = ["pid": 4242, "cwd": checkout.path, "session": "old-build", "recordedAt": stamp, "bootID": GitWriterGuard.currentBootID()]
        try JSONSerialization.data(withJSONObject: sessionRecord, options: [.sortedKeys])
            .write(to: holdersDir.appendingPathComponent("session-old-build.json"))
        let selfPid = ProcessInfo.processInfo.processIdentifier
        let pidRecord: [String: Any] = ["pid": Int(selfPid), "cwd": checkout.path, "recordedAt": stamp, "bootID": GitWriterGuard.currentBootID()]
        try JSONSerialization.data(withJSONObject: pidRecord, options: [.sortedKeys])
            .write(to: holdersDir.appendingPathComponent("\(selfPid).json"))

        let holders = GitWriterGuard.sessionHolders(cwd: checkout, environment: ProcessInfo.processInfo.environment)
        XCTAssertEqual(holders.map(\.session), ["old-build"], "G1: a session hold outlives the elapsed-time bound")
        _ = GitWriterGuard.liveHolders(in: holdersDir, selfPid: selfPid)
        let records = (try? FileManager.default.contentsOfDirectory(atPath: holdersDir.path)) ?? []
        XCTAssertTrue(records.contains("session-old-build.json"), "the harness-run path does not expire session holds either: \(records)")
        XCTAssertFalse(records.contains("\(selfPid).json"), "pid-record expiry is unchanged: \(records)")
    }

    /// G2: a hold is pruned only when the session is positively settled —
    /// blocked and idle (hc's alive vocabulary) keep it; a finished session
    /// is pruned and the next run proceeds.
    func testPruneKeepsBlockedOrIdleHoldsAndPrunesOnlySettledOnes() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        setMode("ok")
        var first = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build1", "cargo", "test"])
        let firstCaptured = await capture { try await runParsed(first) }
        XCTAssertNil(firstCaptured.error, "the first task spawns: \(firstCaptured.error.map { String(describing: $0) } ?? "")")
        let holdersPath = try holdersDirectory(of: checkout).path

        // hc reports the session blocked — alive, not settled: the hold stands.
        setMode("ls-blocked-build1")
        var blocked = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build2", "cargo", "test"])
        let blockedCaptured = await capture { try await runParsed(blocked) }
        XCTAssertEqual(blockedCaptured.exitCode, 1, "a blocked session's hold keeps refusing")
        XCTAssertTrue(blockedCaptured.stderr.contains("held by live task session 'build1'"), blockedCaptured.stderr)
        var records = (try? FileManager.default.contentsOfDirectory(atPath: holdersPath)) ?? []
        XCTAssertTrue(records.contains("session-build1.json"), "a blocked session's hold is kept: \(records)")

        // idle likewise — hc's alive vocabulary is broader than "live".
        setMode("ls-idle-build1")
        var idle = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build3", "cargo", "test"])
        let idleCaptured = await capture { try await runParsed(idle) }
        XCTAssertEqual(idleCaptured.exitCode, 1, "an idle session's hold keeps refusing")
        XCTAssertTrue(idleCaptured.stderr.contains("held by live task session 'build1'"), idleCaptured.stderr)

        // finished: the hold is pruned and the run proceeds.
        setMode("ls-finished-build1")
        var settledRun = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build4", "cargo", "test"])
        let settledCaptured = await capture { try await runParsed(settledRun) }
        XCTAssertNil(settledCaptured.error, "a finished session's hold is pruned: \(settledCaptured.error.map { String(describing: $0) } ?? "")")
        records = (try? FileManager.default.contentsOfDirectory(atPath: holdersPath)) ?? []
        XCTAssertFalse(records.contains("session-build1.json"), "the settled hold was pruned: \(records)")
        XCTAssertTrue(records.contains("session-build4.json"), "the new task holds under its own session: \(records)")
        let runLines = argsLog().components(separatedBy: "\n").filter { $0.hasPrefix("run ") }
        XCTAssertEqual(runLines.count, 2, "only the first and the settled run spawned: \(argsLog())")
    }

    /// G4: "build.1" and "build_1" slug to the same record name — a prune or
    /// a relabel for one label must never touch the other session's record.
    func testSessionRecordSlugCollisionKeepsTheOtherSessionsHold() throws {
        let checkout = try makeCheckout()
        let holdersDir = try holdersDirectory(of: checkout)
        try FileManager.default.createDirectory(at: holdersDir, withIntermediateDirectories: true)
        XCTAssertEqual(GitWriterGuard.sessionRecordName(session: "build.1"), GitWriterGuard.sessionRecordName(session: "build_1"), "the collision the guard must survive")
        let record: [String: Any] = ["pid": 4242, "cwd": checkout.path, "session": "build_1", "recordedAt": ISO8601DateFormatter().string(from: Date()), "bootID": GitWriterGuard.currentBootID()]
        try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
            .write(to: holdersDir.appendingPathComponent("session-build_1.json"))
        let env = ProcessInfo.processInfo.environment
        // Pruning the OTHER label's slug keeps the record:
        XCTAssertFalse(GitWriterGuard.pruneSession(cwd: checkout, environment: env, session: "build.1"), "a colliding record names another session — kept")
        XCTAssertTrue(FileManager.default.fileExists(atPath: holdersDir.appendingPathComponent("session-build_1.json").path))
        // Relabelling onto a slug another session owns refuses:
        XCTAssertThrowsError(try GitWriterGuard.relabel(cwd: checkout, environment: env, session: "build.1")) { error in
            guard case GitWriterGuard.GuardError.sessionRecordCollision = error else {
                return XCTFail("the collision refusal: \(error)")
            }
        }
        XCTAssertEqual(GitWriterGuard.sessionHolders(cwd: checkout, environment: env).map(\.session), ["build_1"], "the other session's hold is untouched")
        // Pruning the OWNING label still works:
        XCTAssertTrue(GitWriterGuard.pruneSession(cwd: checkout, environment: env, session: "build_1"))
        XCTAssertFalse(FileManager.default.fileExists(atPath: holdersDir.appendingPathComponent("session-build_1.json").path))
    }

    /// G3: a spawn that succeeded is never left unheld — when the wait leg
    /// fails after the spawn, the session hold stands (the old code released
    /// the record here while the task kept running).
    func testSpawnThenWaitFailureKeepsTheSessionHold() async throws {
        try writeSeats()
        let checkout = try makeCheckout()
        setMode("wait-fail")
        var command = try TaskRun.parseAsRoot(["--cwd", checkout.path, "--name", "holdbuild", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNotNil(captured.error, "the wait failure is honest, not swallowed")
        let records = (try? FileManager.default.contentsOfDirectory(atPath: holdersDirectory(of: checkout).path)) ?? []
        XCTAssertTrue(records.contains("session-holdbuild.json"), "the spawned task's hold survives the failed wait leg: \(records)")
    }

    // MARK: - task read / wait / stop / rm

    func testTaskObservationAndControlVerbsRouteThroughTheTrait() async throws {
        try writeSeats()
        var read = try TaskRead.parseAsRoot(["build"])
        let readCaptured = await capture { try await runParsed(read) }
        XCTAssertNil(readCaptured.error)
        XCTAssertTrue(readCaptured.stdout.contains("PASS — all fixes verified."), "the task terminal reads: \(readCaptured.stdout)")
        XCTAssertTrue(argsLog().contains("read build --json"), "the target is the session name: \(argsLog())")

        setMode("exit3")
        var wait = try TaskWait.parseAsRoot(["build"])
        let waitCaptured = await capture { try await runParsed(wait) }
        XCTAssertEqual(waitCaptured.exitCode, 3, "the task wait passes the exit code through")
        XCTAssertTrue(waitCaptured.stdout.contains("exited with code 3"), "the honest line says the code: \(waitCaptured.stdout)")

        var stop = try TaskStop.parseAsRoot(["build"])
        let stopCaptured = await capture { try await runParsed(stop) }
        XCTAssertNil(stopCaptured.error)
        XCTAssertTrue(stopCaptured.stdout.contains("stopped build"), "the kill is reported: \(stopCaptured.stdout)")
        XCTAssertTrue(argsLog().contains("kill build --json"), "the stop is the trait's kill: \(argsLog())")

        var rm = try TaskRm.parseAsRoot(["build"])
        let rmCaptured = await capture { try await runParsed(rm) }
        XCTAssertNil(rmCaptured.error)
        XCTAssertTrue(rmCaptured.stdout.contains("removed build"), "the removal is reported: \(rmCaptured.stdout)")
        XCTAssertTrue(argsLog().contains("rm build --json"), "the removal is hc rm: \(argsLog())")
    }

    func testTaskWaitUnsettledIsTheHonest124() async throws {
        try writeSeats()
        setMode("hang")
        var wait = try TaskWait.parseAsRoot(["build", "--timeout", "2"])
        let captured = await capture { try await runParsed(wait) }
        XCTAssertEqual(captured.exitCode, 124)
        XCTAssertTrue(captured.stdout.contains("still running"), "the honest timeout says so: \(captured.stdout)")
    }

    // MARK: - XP keying (q-14-2 step 4, TOB-10)

    func testWorkItemKeysTheNewPayingVerbs() throws {
        let interrupt = try Agent.parseAsRoot(["flint", "interrupt"])
        XCTAssertEqual(Tob.workItem(for: interrupt), Tob.UsageWorkItem(verb: "agent-interrupt", target: "flint"))
        let rm = try Agent.parseAsRoot(["flint", "rm"])
        XCTAssertEqual(Tob.workItem(for: rm), Tob.UsageWorkItem(verb: "agent-rm", target: "flint"))

        let taskRun = try TaskRun.parseAsRoot(["--name", "build", "cargo", "test"])
        XCTAssertEqual(Tob.workItem(for: taskRun), Tob.UsageWorkItem(verb: "task-run", target: "cargo test"))
        let taskStop = try TaskStop.parseAsRoot(["build"])
        XCTAssertEqual(Tob.workItem(for: taskStop), Tob.UsageWorkItem(verb: "task-stop", target: "build"))
        // F3 (REVIEW-q142): task rm removes state like agent rm does — it
        // pays, and the old no-pay asymmetry is gone.
        let taskRm = try TaskRm.parseAsRoot(["build"])
        XCTAssertEqual(Tob.workItem(for: taskRm), Tob.UsageWorkItem(verb: "task-rm", target: "build"))

        let harnessRun = try Tob.parseAsRoot(["harness", "run", "flint", "do the thing"])
        XCTAssertEqual(Tob.workItem(for: harnessRun), Tob.UsageWorkItem(verb: "harness-run", target: "flint"),
                       "the pre-existing pay gap the inventory settled: harness run pays usage:harness-run:<seat>")
    }

    func testWorkItemLeavesTheReadsUnpaid() throws {
        XCTAssertNil(Tob.workItem(for: try TaskRead.parseAsRoot(["build"])), "task read never pays")
        XCTAssertNil(Tob.workItem(for: try TaskWait.parseAsRoot(["build"])), "task wait never pays")
        XCTAssertNil(Tob.workItem(for: try Agent.parseAsRoot(["flint", "read"])), "agent read never pays")
        XCTAssertNil(Tob.workItem(for: try Agent.parseAsRoot(["flint", "wait"])), "agent wait never pays")
        // task rm is NOT here: F3 settled it as a paying removal, like agent rm.
    }

    func testUsageKeysForTheNewVerbs() {
        // The free-text command target is keyed by the stable short hash (the
        // existing rule), the seat/target verbs ride raw.
        let runKey = Tob.usageWorkItemKey(verb: "task-run", target: "cargo test")
        XCTAssertTrue(runKey.hasPrefix("usage:task-run:"), "got \(runKey)")
        let hashed = String(runKey.dropFirst("usage:task-run:".count))
        XCTAssertEqual(hashed.count, 12, "the free-text target is the 12-hex short hash: \(runKey)")
        XCTAssertTrue(hashed.allSatisfy { $0.isHexDigit }, "the hash is hex: \(runKey)")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "task-stop", target: "build"), "usage:task-stop:build")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "task-rm", target: "build"), "usage:task-rm:build")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "agent-interrupt", target: "flint"), "usage:agent-interrupt:flint")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "agent-rm", target: "flint"), "usage:agent-rm:flint")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "harness-run", target: "flint"), "usage:harness-run:flint")
    }

    // MARK: - agents --json / --all

    func testAgentsJsonCarriesAddressesCapViewAndUnavailableReasons() async throws {
        try writeSeats()
        var command = try AgentsCommand.parseAsRoot(["--json"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        let object = try JSONSerialization.jsonObject(with: Data(captured.stdout.utf8)) as? [String: Any]
        XCTAssertNotNil(object, "the JSON surface prints: \(captured.stdout)")
        XCTAssertEqual(object?["count_known"] as? Bool, false, "the count is unknown while the daemon source is down — fail closed, the report says so")
        XCTAssertEqual(object?["live"] as? Int, 1)
        let agents = object?["agents"] as? [[String: Any]]
        XCTAssertEqual(agents?.count, 1)
        XCTAssertEqual(agents?.first?["address"] as? String, "t9f", "every row carries its session address")
        XCTAssertEqual(agents?.first?["source"] as? String, "herdr")
        let unavailable = object?["unavailable"] as? [String: String]
        XCTAssertTrue(unavailable?["daemon-rune"]?.contains("tob daemon is not serving") == true,
                      "the down source degrades honestly with its reason: \(unavailable ?? [:])")
    }

    func testAgentsAllAddsFinishedTerminalsWithoutCountingThem() async throws {
        try writeSeats()
        var command = try AgentsCommand.parseAsRoot(["--json"])
        let plain = await capture { try await runParsed(command) }
        let plainAgents = ((try JSONSerialization.jsonObject(with: Data(plain.stdout.utf8)) as? [String: Any])?["agents"]) as? [[String: Any]]
        XCTAssertEqual(plainAgents?.count, 1, "the plain view is the live terminals only: \(plain.stdout)")

        var allCommand = try AgentsCommand.parseAsRoot(["--all", "--json"])
        let all = await capture { try await runParsed(allCommand) }
        let allObject = try JSONSerialization.jsonObject(with: Data(all.stdout.utf8)) as? [String: Any]
        let allAgents = allObject?["agents"] as? [[String: Any]]
        XCTAssertEqual(allAgents?.count, 2, "--all adds the finished terminal: \(all.stdout)")
        XCTAssertEqual(allObject?["live"] as? Int, 1, "the finished terminal never counts against the cap")
        XCTAssertTrue(allAgents?.contains { ($0["finished"] as? Bool) == true } == true, "the finished row is marked")
        XCTAssertTrue(allAgents?.contains { $0["address"] as? String == "t9g" } == true, "the finished row carries its address")
    }

    // MARK: - the idle settle (REVIEW-q142 F4)

    /// The documented hc status settle of an idle terminal: ended, no child
    /// exit, `reason: "status"`, `status: "idle"`. The session-level wait maps
    /// it to `.done` — "wait until it stops working": an idle session has
    /// stopped working and answers at once, as the surfaces promise.
    func testAgentWaitOnAnIdleSessionAnswersDoneAtOnce() async throws {
        try writeSeats()
        setMode("idle")
        var command = try Agent.parseAsRoot(["flint", "wait"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "an idle session is a settled answer, never the unobserved exit 2: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("t9f done"), captured.stdout)
    }

    func testTaskWaitOnAnIdleSessionIsDone() async throws {
        try writeSeats()
        setMode("idle")
        var command = try TaskWait.parseAsRoot(["build"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "the task family shares the session-level wait: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("task build done"), captured.stdout)
    }

    // MARK: - plain refusals for hc not_found (REVIEW-q142 F5)

    func testTaskVerbsMapHcNotFoundToAPlainRefusal() async throws {
        try writeSeats()
        setMode("notfound")
        for (verb, prefix) in [("read", "task read:"), ("wait", "task wait:"), ("stop", "task stop:"), ("rm", "task rm:")] {
            let command: ParsableCommand
            switch verb {
            case "read": command = try TaskRead.parseAsRoot(["typo"])
            case "wait": command = try TaskWait.parseAsRoot(["typo"])
            case "stop": command = try TaskStop.parseAsRoot(["typo"])
            default: command = try TaskRm.parseAsRoot(["typo"])
            }
            let captured = await capture { try await runParsed(command) }
            XCTAssertEqual(captured.exitCode, 1, "\(verb) refuses")
            XCTAssertTrue(captured.stderr.contains(prefix), captured.stderr)
            XCTAssertTrue(captured.stderr.contains("no task session named \"typo\""), "\(verb): the plain line names the target: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains("tob agents --all"), "\(verb): the refusal names where to look: \(captured.stderr)")
            XCTAssertFalse(captured.stderr.contains("exited 3"), "\(verb): no raw harness blob: \(captured.stderr)")
        }
    }

    func testAgentReadOnAVanishedTerminalRefusesPlainly() async throws {
        try writeSeats()
        setMode("notfound")
        var command = try Agent.parseAsRoot(["flint", "read"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("agent read:"), captured.stderr)
        XCTAssertTrue(captured.stderr.contains("gone (hc not_found)"), captured.stderr)
        XCTAssertFalse(captured.stderr.contains("exited 3"), "no raw harness blob: \(captured.stderr)")
    }

    /// G5 (review of d5f64e8): the not_found mapping covers the whole
    /// session-verb family, not just `agent read` — wait, interrupt and rm
    /// share the catch pattern and refuse plainly the same way.
    func testAgentSessionVerbsMapHcNotFoundToAPlainRefusal() async throws {
        try writeSeats()
        setMode("notfound")
        for (verb, prefix) in [("wait", "agent wait:"), ("interrupt", "agent interrupt:")] {
            let command: ParsableCommand
            switch verb {
            case "wait": command = try Agent.parseAsRoot(["flint", "wait"])
            default: command = try Agent.parseAsRoot(["flint", "interrupt"])
            }
            let captured = await capture { try await runParsed(command) }
            XCTAssertEqual(captured.exitCode, 1, "\(verb) refuses")
            XCTAssertTrue(captured.stderr.contains(prefix), captured.stderr)
            XCTAssertTrue(captured.stderr.contains("hc not_found"), "\(verb): the plain line says what happened: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains("tob agents --all"), "\(verb): the refusal names where to look: \(captured.stderr)")
            XCTAssertFalse(captured.stderr.contains("exited 3"), "\(verb): no raw harness blob: \(captured.stderr)")
        }
        // rm: the seat's terminal lists as finished, then hc rm answers
        // not_found — the terminal vanished between listing and removing.
        setMode("finished-rm-notfound")
        var rm = try Agent.parseAsRoot(["flint", "rm"])
        let rmCaptured = await capture { try await runParsed(rm) }
        XCTAssertEqual(rmCaptured.exitCode, 1, "rm refuses")
        XCTAssertTrue(rmCaptured.stderr.contains("agent rm:"), rmCaptured.stderr)
        XCTAssertTrue(rmCaptured.stderr.contains("hc not_found"), rmCaptured.stderr)
        XCTAssertTrue(rmCaptured.stderr.contains("tob agents --all"), rmCaptured.stderr)
        XCTAssertFalse(rmCaptured.stderr.contains("exited 3"), "no raw harness blob: \(rmCaptured.stderr)")
    }

    // MARK: - the agents --json honesty seam (REVIEW-q142 F7)

    func testAgentsJsonEncodingFailureIsAPlainRefusalNotAnEmptyObject() throws {
        XCTAssertThrowsError(try AgentsCommand.utf8Text(from: Data([0xff, 0xfe, 0xfd]))) { error in
            XCTAssertTrue(String(describing: error).contains("UTF-8"), "the refusal is honest about the failure: \(error)")
        }
        XCTAssertEqual(try AgentsCommand.utf8Text(from: Data("{}".utf8)), "{}", "the happy path still prints")
    }

    // MARK: - cap headroom and ordering (REVIEW-q142 F8)

    func testTaskRunSucceedsWithHeadroomUnderTheCap() async throws {
        // The cap tests proved refusal only: with headroom (cap 2, one live
        // daemon session, herdr answering empty) the run proceeds and spawns.
        try writeSeats(extra: """
        [agents]
        max_live = 2
        """)
        let (responder, shortHome) = try startDaemonAtShortHome(sessionsJSON: "[{\"name\":\"q14-fake\",\"state\":\"live\",\"idle\":true}]")
        defer {
            terminateAndReap(responder)
            try? FileManager.default.removeItem(at: shortHome)
        }
        setMode("ls-empty")
        let checkout = try makeCheckout()
        var command = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "the run has headroom and proceeds: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("build started (t9f)"), captured.stdout)
        XCTAssertTrue(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "the task spawned: \(argsLog())")
    }

    func testTaskRunRefusesAtTheCapBeforeTheWriterGuard() async throws {
        // Both would refuse: the cap fires FIRST (the harness run's own
        // order), so the refusal names the cap — the held checkout never
        // gets to speak.
        try writeSeats(extra: """
        [agents]
        max_live = 1
        """)
        let (responder, shortHome) = try startDaemonAtShortHome(sessionsJSON: "[{\"name\":\"q14-fake\",\"state\":\"live\",\"idle\":true}]")
        defer {
            terminateAndReap(responder)
            try? FileManager.default.removeItem(at: shortHome)
        }
        setMode("ls-empty")
        let checkout = try makeCheckout()
        try holdCheckoutWithAForeignWriter(checkout)
        var command = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("live-agent cap reached: 1 of 1"), "the cap refusal names the count: \(captured.stderr)")
        XCTAssertFalse(captured.stderr.contains("own worktree"), "the cap refuses before the guard ever speaks: \(captured.stderr)")
        XCTAssertFalse(captured.stderr.contains("held by"), "the guard never speaks at the cap: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns at the cap: \(argsLog())")
    }

    // MARK: - the rune addressed send, daemon up (REVIEW-q142 F8)

    func testAgentSendAddressOnARuneSeatWithTheDaemonServingLandsTheReport() async throws {
        try writeSeats()
        let (responder, shortHome) = try startDaemonAtShortHome(sessionsJSON: "[{\"name\":\"runie-session\",\"state\":\"live\",\"idle\":true}]")
        defer {
            terminateAndReap(responder)
            try? FileManager.default.removeItem(at: shortHome)
        }
        var command = try Agent.parseAsRoot(["runie", "send", "--address", "t9f", "the report"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error, "the daemon-up addressed send settles: \(captured.error.map { String(describing: $0) } ?? "")")
        XCTAssertTrue(captured.stdout.contains("t9f done"), "the report lands on the daemon-owned session: \(captured.stdout)")
    }

    // MARK: - agents --json with both sources answering (REVIEW-q142 F8)

    func testAgentsJsonWithBothSourcesAnswering() async throws {
        try writeSeats()
        let (responder, shortHome) = try startDaemonAtShortHome(sessionsJSON: "[{\"name\":\"q14-fake\",\"state\":\"live\",\"idle\":true}]")
        defer {
            terminateAndReap(responder)
            try? FileManager.default.removeItem(at: shortHome)
        }
        // herdr answers too (the default mode: one live terminal).
        var command = try AgentsCommand.parseAsRoot(["--json"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertNil(captured.error)
        let object = try JSONSerialization.jsonObject(with: Data(captured.stdout.utf8)) as? [String: Any]
        XCTAssertNotNil(object, "the JSON surface prints: \(captured.stdout)")
        XCTAssertEqual(object?["count_known"] as? Bool, true, "both sources answered — the count is known: \(captured.stdout)")
        XCTAssertEqual(object?["live"] as? Int, 2, "one daemon session + one herdr terminal: \(captured.stdout)")
        let agents = object?["agents"] as? [[String: Any]]
        XCTAssertEqual(agents?.count, 2)
        XCTAssertTrue(agents?.contains { ($0["source"] as? String) == "daemon-rune" && ($0["name"] as? String) == "q14-fake" } == true,
                      "the daemon row is there: \(captured.stdout)")
        XCTAssertTrue(agents?.contains { ($0["source"] as? String) == "herdr" && ($0["address"] as? String) == "t9f" } == true,
                      "the herdr row carries its address: \(captured.stdout)")
    }
}
