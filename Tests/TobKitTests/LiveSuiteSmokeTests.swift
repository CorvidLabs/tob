import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/**
 Live end-to-end suite smoke tests (live-suite-1 / REQ-core-40, the
 `scripts/live-suite.sh` one-command suite).

 The suite is bash; the agent backend it drives is the real `tob` binary. Per the
 house rule (TOB-9), the real path is under test here: the real script runs and the
 REAL `tob` surface is faked only at the executable boundary (a bash stand-in that
 records its argv / env and answers canned outcomes) — no mock servers, no RPC.
 */
final class LiveSuiteSmokeTests: XCTestCase {

    // MARK: - fixtures

    private var repoRoot: URL!
    private var suiteScriptURL: URL!
    private var fakeTobDir: URL!
    private var fakeTobScript: URL!
    private var fakeTobArgsFile: URL!
    private var fakeTobEnvFile: URL!
    private var homeDir: URL!
    private var tempRoot: URL!
    private var questsRoot: URL!
    private var partiesRoot: URL!
    private var configHome: URL!
    private var ledgerRoot: URL!
    private var liveProcess: Process?
    private var fakeTobTomlCopy: URL!

    override func setUpWithError() throws {
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        let candidate = cwd.appendingPathComponent("scripts/live-suite.sh")
        repoRoot = FileManager.default.fileExists(atPath: candidate.path)
            ? cwd
            : URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
        suiteScriptURL = repoRoot.appendingPathComponent("scripts/live-suite.sh")
        XCTAssertTrue(FileManager.default.fileExists(atPath: suiteScriptURL.path), "scripts/live-suite.sh must exist in the repo")

        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-live-suite-tests-\(UUID().uuidString)", isDirectory: true)
        homeDir = tempRoot.appendingPathComponent("home", isDirectory: true)
        questsRoot = tempRoot.appendingPathComponent("quests", isDirectory: true)
        partiesRoot = tempRoot.appendingPathComponent("parties", isDirectory: true)
        configHome = tempRoot.appendingPathComponent("config", isDirectory: true)
        ledgerRoot = tempRoot.appendingPathComponent("ledger", isDirectory: true)
        let dirs: [URL] = [tempRoot!, homeDir!, questsRoot!, partiesRoot!, configHome!, ledgerRoot!]
        for dir in dirs {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        fakeTobDir = tempRoot.appendingPathComponent("fakebin", isDirectory: true)
        fakeTobScript = fakeTobDir.appendingPathComponent("tob", isDirectory: false)
        fakeTobArgsFile = tempRoot.appendingPathComponent("fake-tob-args.log")
        fakeTobEnvFile = tempRoot.appendingPathComponent("fake-tob-env.txt")
        fakeTobTomlCopy = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-live-suite-fake-tob-toml-\(UUID().uuidString)", isDirectory: false)
        try FileManager.default.createDirectory(at: fakeTobDir, withIntermediateDirectories: true)
        try Self.writeFakeTob(scriptURL: fakeTobScript, argsFile: fakeTobArgsFile, envFile: fakeTobEnvFile)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", fakeTobScript.path]
        try chmod.run()
        chmod.waitUntilExit()
    }

    override func tearDownWithError() throws {
        if let process = liveProcess, process.isRunning {
            process.terminate()
            process.waitUntilExit()
        }
        liveProcess = nil
        if FileManager.default.fileExists(atPath: tempRoot.path) {
            _ = try? FileManager.default.removeItem(at: tempRoot)
        }
    }

    // MARK: - helpers

    private static func writeFakeTob(scriptURL: URL, argsFile: URL, envFile: URL) throws {
        let script = """
#!/bin/bash
printf '%s\\n' "$*" >> "${FAKE_TOB_ARGS_FILE}"
env | grep -E '^TOB_' > "${FAKE_TOB_ENV_FILE}"
if [ -n "${TOB_SEATS:-}" ]; then cp "${TOB_SEATS}" "${FAKE_TOB_TOBTOML}"; fi
case "$1" in
  hc)
    printf '{"terminals":[],"hidden_finished":0}\\n'
    exit 0
    ;;
  ledger)
    if [ "${FAKE_TOB_FAIL_LEDGER:-0}" = "1" ]; then
      echo "ledger verify: hash chain broken" >&2
      exit 1
    fi
    exit 0
    ;;
  agent)
    if [ "${FAKE_TOB_TAMPER_SENTINEL:-0}" = "1" ]; then
      if [ -d "${HOME}/.tob/quests" ]; then
        printf 'tampered\\n' > "${HOME}/.tob/quests/tob-live-suite-sentinel"
      fi
    fi
    if [ "${3:-}" = "stop" ]; then
      printf '%s\\n' "no live session"
    fi
    exit 0
    ;;
  party|quest)
    exit 0
    ;;
esac
exit 0
"""
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
    }

    private func runSuite(failLedger: Bool = false, tamperSentinel: Bool = false, liveBackend: String? = nil) throws -> (code: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [suiteScriptURL.path]
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "\(fakeTobDir.path):/usr/bin:/bin:/usr/local/bin:/opt/homebrew/bin"
        env["HOME"] = homeDir.path
        env["TOB_QUESTS"] = questsRoot.path
        env["TOB_PARTIES"] = partiesRoot.path
        env["TOB_CONFIG_HOME"] = configHome.path
        env["TOB_LEDGER"] = ledgerRoot.path
        env["TOB_SEATS"] = configHome.appendingPathComponent("tob.toml", isDirectory: false).path
        env["FAKE_TOB_ARGS_FILE"] = fakeTobArgsFile.path
        env["FAKE_TOB_ENV_FILE"] = fakeTobEnvFile.path
        env["FAKE_TOB_FAIL_LEDGER"] = failLedger ? "1" : "0"
        env["FAKE_TOB_TAMPER_SENTINEL"] = tamperSentinel ? "1" : "0"
        env["FAKE_TOB_TOBTOML"] = fakeTobTomlCopy.path
        if let liveBackend { env["TOB_LIVE_BACKEND"] = liveBackend }
        process.environment = env

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        let stdoutHandle = stdoutPipe.fileHandleForReading
        let stderrHandle = stderrPipe.fileHandleForReading
        liveProcess = process
        try process.run()
        let outData = stdoutHandle.readDataToEndOfFile()
        let errData = stderrHandle.readDataToEndOfFile()
        let out = String(data: outData, encoding: .utf8) ?? ""
        let err = String(data: errData, encoding: .utf8) ?? ""
        liveProcess = nil
        if process.isRunning {
            process.waitUntilExit()
        }
        return (process.terminationStatus, out, err)
    }

    // MARK: - tests

    func testLiveSuiteRunsAllStepsAndExitsZero() throws {
        let (code, out, err) = try runSuite()
        XCTAssertEqual(code, 0, "the suite must exit 0 when every step passes; stderr: \(err)")
        for step in ["cast", "send", "do-quest", "poll", "stop", "status", "ledger-verify"] {
            XCTAssertTrue(out.contains("PASS \(step)"), "expected PASS \(step) in suite output; got: \(out)")
        }
        let written = try String(contentsOf: fakeTobTomlCopy, encoding: .utf8) ?? ""
        XCTAssertTrue(written.contains("[seats.live-"), "the run-local tob.toml must declare run-tagged seats; got: \(written)")
        XCTAssertTrue(written.contains("advisor"), "the run-local tob.toml must declare the advisor seats; got: \(written)")
        XCTAssertTrue(written.contains("harness = \"herdr\""), "the run-local tob.toml must bind the present harness; got: \(written)")
    }

    func testLiveSuiteRuneBackendLegNamesRuneWhenTheRunNamesIt() throws {
        // REQ-core-42 (rune backend leg): when the run configuration names the
        // rune backend (TOB_LIVE_BACKEND=rune), the same smoke flow drives a
        // rune-backed seat through the live oMLX path instead of the Herdr
        // backend — reuse the one suite, add the leg.
        let (code, out, err) = try runSuite(liveBackend: "rune")
        XCTAssertEqual(code, 0, """
            the rune leg must run the same smoke flow and exit 0
            stderr: \(err)
            stdout: \(out)
            """)
        for step in ["cast", "send", "do-quest", "poll", "stop", "status", "ledger-verify"] {
            XCTAssertTrue(out.contains("PASS \(step)"), "expected PASS \(step) in the rune-leg suite output; got: \(out)")
        }
        let written = try String(contentsOf: fakeTobTomlCopy, encoding: .utf8) ?? ""
        XCTAssertTrue(written.contains("harness = \"rune\""), "the run-named-rune leg must bind the rune backend; got: \(written)")
        XCTAssertFalse(written.contains("harness = \"herdr\""), "the run-named-rune leg must not bind the Herdr backend; got: \(written)")
    }

    func testLiveSuiteNamesTheFirstFailingStepAndExitsNonZero() throws {
        let (code, out, err) = try runSuite(failLedger: true)
        XCTAssertNotEqual(code, 0, "the suite must exit non-zero when a step fails")
        XCTAssertTrue(out.contains("FAIL ledger-verify"), "expected FAIL ledger-verify in suite output; got: \(out)")
        XCTAssertTrue(err.contains("live-suite: first failing step: ledger-verify"), "expected the failing step named; got: \(err)")
    }

    func testLiveSuiteKeepsRealMachinePathsUntouchedViaSentinel() throws {
        // The real paths exist (under the temp HOME) and carry sentinels; a run
        // must assert they stay untouched and clean them up.
        let realQuests = homeDir.appendingPathComponent(".tob/quests", isDirectory: true)
        try FileManager.default.createDirectory(at: realQuests, withIntermediateDirectories: true)
        let sentinelURL = realQuests.appendingPathComponent("tob-live-suite-sentinel", isDirectory: false)
        try "tob-live-suite-sentinel\n".write(to: sentinelURL, atomically: true, encoding: .utf8)
        let (code, _, err) = try runSuite()
        XCTAssertEqual(code, 0, "the suite must pass with an untouched sentinel in place; stderr: \(err)")
        XCTAssertFalse(FileManager.default.fileExists(atPath: sentinelURL.path), "the untouched sentinel is cleaned up after the run")
    }

    func testLiveSuiteFailsWhenTheRealPathSentinelIsTouched() throws {
        let realQuests = homeDir.appendingPathComponent(".tob/quests", isDirectory: true)
        try FileManager.default.createDirectory(at: realQuests, withIntermediateDirectories: true)
        let sentinelURL = realQuests.appendingPathComponent("tob-live-suite-sentinel", isDirectory: false)
        try "tob-live-suite-sentinel\n".write(to: sentinelURL, atomically: true, encoding: .utf8)
        let (code, _, err) = try runSuite(tamperSentinel: true)
        XCTAssertNotEqual(code, 0, "a touched sentinel must fail the suite")
        XCTAssertTrue(err.contains("FAIL sentinel"), "the touched sentinel must be named as a failing step; got: \(err)")
        XCTAssertEqual((try? String(contentsOf: sentinelURL, encoding: .utf8)) ?? "", "tampered\n", "the tampering must be visible, not rewritten")
    }
}
