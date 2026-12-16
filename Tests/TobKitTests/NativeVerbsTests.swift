import ArgumentParser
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
    /// `FAKE_HC_MODE` (ok / exit3 / hang / interrupt-still / ls-empty /
    /// ls-fail). The shapes are the live hc captures of 2026-12-16.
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
              if [ "$FAKE_HC_MODE" = "finished-only" ]; then
                printf '{"terminals":[{"address":"t9g","state":"finished","name":"tob-flint","template":null}],"hidden_finished":0}\\n'
              else
                printf '{"terminals":[{"address":"t9f","state":"live","name":"tob-flint","template":null},{"address":"t9g","state":"finished","name":"tob-flint","template":null}],"hidden_finished":0}\\n'
              fi
            elif [ "$FAKE_HC_MODE" = "ls-empty" ]; then
              printf '{"terminals":[],"hidden_finished":0}\\n'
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
              *) printf '{"children":[],"ended":true,"exit_code":0,"reason":"exit","status":null,"turn":3}\\n' ;;
            esac
            ;;
          read) printf '{"complete":true,"how":"screen","text":"PASS — all fixes verified.","why":null}\\n' ;;
          get) printf '{"address":"t9f","state":"done","status":{"state":"done"},"name":"tob-flint","template":null,"turn":3}\\n' ;;
          interrupt)
            if [ "$FAKE_HC_MODE" = "interrupt-still" ]; then
              printf '{"outcome":"still_working","key":"ctrl+c"}\\n'
            else
              printf '{"outcome":"stopped","key":"esc"}\\n'
            fi
            ;;
          rm) printf '{"removed":"t9f"}\\n' ;;
          kill) printf '{"stopped":true}\\n' ;;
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
        fflush(stderr)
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
        var command = try TaskRun.parseAsRoot(["--bg", "--name", "build", "echo", "hi"])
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
        var command = try TaskRun.parseAsRoot(["--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 3, "the command's own exit code passes through (hc exec's convention)")
        XCTAssertTrue(captured.stdout.contains("PASS — all fixes verified."), "the command's output rides with the report: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("exited with code 3"), "the honest line says the code: \(captured.stdout)")
        XCTAssertTrue(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("wait t9f") }, "the foreground run waits the session: \(argsLog())")
    }

    func testTaskRunForegroundTimeoutIsTheHonest124() async throws {
        try writeSeats()
        setMode("hang")
        var command = try TaskRun.parseAsRoot(["--timeout", "2", "--name", "build", "cargo", "test"])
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
        var command = try TaskRun.parseAsRoot(["--bg", "--rm", "--name", "build", "cargo", "test"])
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
            responder.terminate()
            try? FileManager.default.removeItem(at: shortHome)
        }
        var command = try TaskRun.parseAsRoot(["--bg", "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("task run refused:"), "the refusal wears the family's prefix: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("live-agent cap reached: 1 of 1"), "the cap refusal names the count: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns at the cap: \(argsLog())")
    }

    /// A fake daemon rune socket: a python3 responder (the SelfUpdateTests
    /// precedent) answering every request with one canned status list — the
    /// wire is newline-delimited JSON. Returns the responder process so the
    /// test terminates it.
    private func startFakeDaemon(socketPath: String, sessionsJSON: String) throws -> Process {
        let script = """
        import socket, sys, json, os
        path = sys.argv[1]
        payload = sys.argv[2]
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
                conn.recv(65536)
                body = json.dumps({"ok": True, "statuses": json.loads(payload)}).encode() + b"\\n"
                conn.sendall(body)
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
        process.arguments = ["python3", scriptURL.path, socketPath, sessionsJSON]
        try process.run()
        let deadline = Date().addingTimeInterval(10)
        while !FileManager.default.fileExists(atPath: socketPath) {
            if Date() > deadline {
                process.terminate()
                throw NSError(domain: "NativeVerbsTests", code: 1, userInfo: [NSLocalizedDescriptionKey: "the fake daemon never bound \(socketPath)"])
            }
            usleep(50_000)
        }
        return process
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
        // live writer: a record naming pid 1 (always alive, no boot id to
        // prune it) with a foreign cwd.
        let checkout = root.appendingPathComponent("checkout", isDirectory: true)
        try FileManager.default.createDirectory(at: checkout, withIntermediateDirectories: true)
        let initResult = try Shell.run("git", arguments: ["init", "-q"], currentDirectory: checkout,
                                       environment: ProcessInfo.processInfo.environment, timeout: 15)
        XCTAssertEqual(initResult.exitCode, 0, "git init failed: \(initResult.standardError)")
        let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: ProcessInfo.processInfo.environment)!
        let holders = gitDir.appendingPathComponent("tob-writers", isDirectory: true)
        try FileManager.default.createDirectory(at: holders, withIntermediateDirectories: true)
        let record = GitWriterGuard.Holder(pid: 1, cwd: "/some/other/worktree", recordedAt: Date(), bootID: nil)
        let recordEncoder = JSONEncoder()
        recordEncoder.dateEncodingStrategy = .iso8601
        try recordEncoder.encode(record).write(to: holders.appendingPathComponent("1.json"))

        var command = try TaskRun.parseAsRoot(["--bg", "--cwd", checkout.path, "--name", "build", "cargo", "test"])
        let captured = await capture { try await runParsed(command) }
        XCTAssertEqual(captured.exitCode, 1)
        XCTAssertTrue(captured.stderr.contains("task run refused:"), "the guard refusal wears the family's prefix: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("own worktree"), "the refusal tells the caller the fix: \(captured.stderr)")
        XCTAssertFalse(argsLog().components(separatedBy: "\n").contains { $0.hasPrefix("run ") }, "nothing spawns into a held checkout: \(argsLog())")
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

        let harnessRun = try Tob.parseAsRoot(["harness", "run", "flint", "do the thing"])
        XCTAssertEqual(Tob.workItem(for: harnessRun), Tob.UsageWorkItem(verb: "harness-run", target: "flint"),
                       "the pre-existing pay gap the inventory settled: harness run pays usage:harness-run:<seat>")
    }

    func testWorkItemLeavesTheReadsUnpaid() throws {
        XCTAssertNil(Tob.workItem(for: try TaskRead.parseAsRoot(["build"])), "task read never pays")
        XCTAssertNil(Tob.workItem(for: try TaskWait.parseAsRoot(["build"])), "task wait never pays")
        XCTAssertNil(Tob.workItem(for: try TaskRm.parseAsRoot(["build"])), "task rm never pays (hc rm is cleanup, not a state change the ledger prices)")
        XCTAssertNil(Tob.workItem(for: try Agent.parseAsRoot(["flint", "read"])), "agent read never pays")
        XCTAssertNil(Tob.workItem(for: try Agent.parseAsRoot(["flint", "wait"])), "agent wait never pays")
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
}