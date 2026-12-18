import Dispatch
import Foundation
import XCTest
import TobKit
@testable import tob
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// The watchdog bound flag for `runTob`: fired on the watchdog queue, read
/// by the test thread after its single waitUntilExit. Locked because two
/// threads touch it (Swift 6 strict concurrency).
private final class RunTimeoutFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var fired = false
    func fire() {
        lock.lock()
        fired = true
        lock.unlock()
    }
    var value: Bool {
        lock.lock()
        defer { lock.unlock() }
        return fired
    }
}

/**
 The retired raw `hc` passthrough (TOB-15, q-14-3): `struct Hc` forwarded
 every argument to the `hc` binary — the unrecorded, uncapped, ungated side
 door. The subcommand is removed from the registered tree, and an invocation
 that still names `hc` is refused at the entry point with one plain line
 naming the replacement verb family (`tob agent`, `tob task`, `tob harness
 run`), never a forward.

 Method: the refusal seam is pure over argv (the `interceptUsageClaim`
 testing pattern); the removal is proven through `Tob.parseAsRoot` — the
 parse the real entry point calls — and the root help; and the real built
 binary is run the way a user runs it against a fake `hc` that records its
 argv, so "never forwarded" is proven by the fake's silence. No mock-server
 harness, no RPC double.
*/
final class HcRetirementTests: XCTestCase {

    // MARK: - real-path helper (the WordingDriftTests pattern)

    private var tobBinaryURL: URL? {
        builtTobExecutable(anchor: HcRetirementTests.self)
    }

    private struct TobRun {
        let status: Int32
        let stdout: String
        let stderr: String
    }

    /// Run the real `tob` binary with the given arguments and environment
    /// additions, capturing both streams; bounded so a hung command fails the
    /// test instead of the suite.
    private func runTob(
        _ arguments: [String],
        extraEnv: [String: String] = [:]
    ) throws -> TobRun {
        guard let binary = tobBinaryURL else {
            fatalError("the built tob binary is not next to the xctest bundle (\(Bundle(for: HcRetirementTests.self).bundleURL.path)); build before testing — the real-path suite must not silently skip")
        }
        var env = ProcessInfo.processInfo.environment
        for (key, value) in extraEnv { env[key] = value }

        let task = Process()
        task.executableURL = binary
        task.arguments = arguments
        task.environment = env
        // The child never inherits the suite's stdin; stdout/stderr are the
        // capture pipes below, so nothing rides the test process's own stdio.
        task.standardInput = FileHandle.nullDevice
        let outPipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe
        try task.run()
        // The 30 s bound is a watchdog kill, NOT an isRunning poll: Foundation's
        // isRunning polls waitpid(WNOHANG), which can REAP the child, and a
        // waitUntilExit that runs after someone else reaped it never gets the
        // exit notification and parks forever (the exit wedge — the same class
        // as Shell.run's fixed timeout). The watchdog kills the pid
        // unconditionally at the bound — signalling a dead or already-reaped
        // pid is a harmless ESRCH — and this thread stays the single
        // waitUntilExit owner; the pipe reads stay drain-first.
        let timedOut = RunTimeoutFlag()
        let pid = task.processIdentifier
        let watchdog = DispatchWorkItem {
            timedOut.fire()
            _ = kill(pid, SIGTERM)
            DispatchQueue.global().asyncAfter(deadline: .now() + .seconds(5)) {
                _ = kill(pid, SIGKILL)
            }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + .seconds(30), execute: watchdog)
        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        // A raw bounded reap, NOT Foundation's waitUntilExit: its runloop-based
        // exit event can be MISSED when the child dies just before the call
        // and the wait then parks forever (sampled live in the NativeVerbs
        // defer wedge). waitpid polls the kernel's child state: cannot miss,
        // cannot hang. The status comes from the raw wait status; the
        // terminationStatus fallback covers a reap by anyone else (ECHILD).
        var rawStatus: Int32 = 0
        var reaped = false
        let reapDeadline = Date().addingTimeInterval(10)
        while Date() < reapDeadline {
            let result = waitpid(pid, &rawStatus, WNOHANG)
            if result == pid { reaped = true; break }
            if result == -1 && errno != EINTR { break }
            usleep(20_000)
        }
        watchdog.cancel()
        let status: Int32
        if reaped {
            // POSIX wait-status bits (the WIF*/WEXIT* macros are not exposed
            // to Swift on Darwin): low 7 bits zero = normal exit, code in
            // bits 8-15; otherwise the child died on the low-7-bit signal.
            status = (rawStatus & 0x7f) == 0
                ? (rawStatus >> 8) & 0xff
                : 128 + (rawStatus & 0x7f)
        } else {
            status = task.terminationStatus
        }
        if timedOut.value {
            XCTFail("tob \(arguments.joined(separator: " ")) did not finish within 30s")
        }
        return TobRun(
            status: status,
            stdout: String(data: outData, encoding: .utf8) ?? "",
            stderr: String(data: errData, encoding: .utf8) ?? ""
        )
    }

    /// A temp home with a minimal seats file and a fake `hc` that records
    /// every argv it is handed: if the retired verb ever forwards, the argv
    /// log exists; the refusal must leave it absent. Isolated from the
    /// machine's real state (HOME, TOB_WORKSPACE, TOB_SEATS, TOB_HC).
    private var root: URL!
    private var fakeHcURL: URL!
    private var fakeHcArgsURL: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-hc-retirement-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        fakeHcURL = root.appendingPathComponent("fake-hc.sh", isDirectory: false)
        let script = """
        #!/bin/bash
        printf '%s\\n' "$@" >> "$FAKE_HC_ARGS_FILE"
        echo '{"kind":"fake","ok":true}'
        """
        try script.write(to: fakeHcURL, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", fakeHcURL.path]
        try chmod.run()
        chmod.waitUntilExit()

        fakeHcArgsURL = root.appendingPathComponent("fake-hc-args.log", isDirectory: false)
    }

    override func tearDownWithError() throws {
        if let root { try? FileManager.default.removeItem(at: root) }
    }

    private func isolatedEnv() -> [String: String] {
        let seats = root.appendingPathComponent("tob.toml")
        let text = """
        [seats.alpha]
        harness = "herdr"
        template = "alpha-worker"
        model = "omlx/alpha-model"
        provider = "omlx"
        """
        try? text.write(to: seats, atomically: true, encoding: .utf8)
        return [
            "HOME": root.appendingPathComponent("home", isDirectory: true).path,
            "TOB_WORKSPACE": root.appendingPathComponent("workspace", isDirectory: true).path,
            "TOB_SEATS": seats.path,
            "TOB_HC": fakeHcURL.path,
            "FAKE_HC_ARGS_FILE": fakeHcArgsURL.path,
        ]
    }

    // MARK: - the refusal seam (pure over argv)

    func testRefusalSeamNamesTheReplacementVerbFamily() {
        for argv in [["hc"], ["hc", "ls"], ["hc", "--", "--help"], ["hc", "run", "qwen4-worker", "task"]] {
            let refusal = HcRetirement.refusal(for: argv)
            XCTAssertNotNil(refusal, "an argv naming hc gets the refusal: \(argv)")
            let line = refusal ?? ""
            XCTAssertTrue(line.contains("tob hc is retired"), "the line states the retirement: \(line)")
            XCTAssertTrue(line.contains("tob agent"), "the line names tob agent: \(line)")
            XCTAssertTrue(line.contains("tob task"), "the line names tob task: \(line)")
            XCTAssertTrue(line.contains("tob harness run"), "the line names tob harness run: \(line)")
        }
    }

    func testRefusalSeamIsNilForEveryOtherArgv() {
        for argv in [[], ["harness"], ["harness", "run", "alpha", "task"], ["task", "run", "cargo", "test"], ["agents", "--json"], ["agent", "alpha", "read"], ["hcp"], ["chough"], ["--version"], ["hcx", "ls"]] {
            XCTAssertNil(HcRetirement.refusal(for: argv), "only the retired verb is refused: \(argv)")
        }
    }

    // MARK: - the registered tree no longer carries hc

    func testRegisteredTreeNoLongerParsesTheHcSubcommand() throws {
        // Before the change `struct Hc` parsed; the tree must now refuse it.
        XCTAssertThrowsError(try Tob.parseAsRoot(["hc", "ls"]), "hc is no longer a registered subcommand")
        XCTAssertThrowsError(try Tob.parseAsRoot(["hc"]), "bare hc is no longer a registered subcommand")
        XCTAssertThrowsError(try Tob.parseAsRoot(["hc", "--", "--help"]), "hc -- --help is no longer a registered subcommand")
        // The neighboring verbs still parse: the removal is scoped to hc.
        XCTAssertNoThrow(try Tob.parseAsRoot(["harness"]), "the harness parent still parses")
        XCTAssertNoThrow(try Tob.parseAsRoot(["agents"]), "agents still parses")
    }

    func testRootHelpNoLongerRendersTheRetiredAbstract() throws {
        let help = TobSurface.helpMessage(for: Tob.self)
        XCTAssertFalse(help.isEmpty)
        XCTAssertFalse(
            help.contains("Forward arguments to Herdr Core"),
            "the retired passthrough's abstract no longer renders: \(help)")
        XCTAssertTrue(help.contains("harness"), "the neighboring verb still renders: \(help)")
    }

    // MARK: - the real binary refuses, and never forwards

    func testRealBinaryRefusesHcInvocationsWithoutEverInvokingHc() throws {
        let env = isolatedEnv()
        let invocations: [[String]] = [
            ["hc", "ls"],
            ["hc"],
            ["hc", "--", "--help"],
            ["hc", "read", "w-issue"],
            ["--as", "alpha", "hc", "ls"],
        ]
        for argv in invocations {
            let run = try runTob(argv, extraEnv: env)
            XCTAssertEqual(run.status, 1, "tob \(argv.joined(separator: " ")) refuses with exit 1; stderr: \(run.stderr)")
            XCTAssertTrue(
                run.stderr.contains("tob hc is retired"),
                "the plain refusal line rides stderr; stderr: \(run.stderr)")
            XCTAssertTrue(run.stderr.contains("tob agent"), "the refusal names tob agent; stderr: \(run.stderr)")
            XCTAssertTrue(run.stderr.contains("tob task"), "the refusal names tob task; stderr: \(run.stderr)")
            XCTAssertTrue(run.stderr.contains("tob harness run"), "the refusal names tob harness run; stderr: \(run.stderr)")
            XCTAssertEqual(run.stdout, "", "stdout stays clean on the refusal: \(run.stdout)")
            XCTAssertFalse(
                FileManager.default.fileExists(atPath: fakeHcArgsURL.path),
                "the hc binary is never invoked for tob \(argv.joined(separator: " ")) — the argv log must not exist")
        }
    }

    /// The retirement never reaches the XP pay site: a refused invocation
    /// records no usage row even under a valid seat claim (the intercept
    /// exits before dispatch; the claim is only spent by a paying command).
    func testRefusedHcInvocationPaysNoXP() throws {
        var env = isolatedEnv()
        let ledgerDir = root.appendingPathComponent("ledger", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerDir, withIntermediateDirectories: true)
        env["TOB_LEDGER"] = ledgerDir.path
        let run = try runTob(["--as", "alpha", "hc", "ls"], extraEnv: env)
        XCTAssertEqual(run.status, 1, "the refusal exits 1; stderr: \(run.stderr)")
        let ledgerFile = ledgerDir.appendingPathComponent("events.jsonl")
        let ledgerText = (try? String(contentsOf: ledgerFile, encoding: .utf8)) ?? ""
        XCTAssertFalse(
            ledgerText.contains("usage:hc"),
            "no usage:hc row is ever written — the passthrough paid nothing and the refusal pays nothing; ledger: \(ledgerText)")
    }
}
