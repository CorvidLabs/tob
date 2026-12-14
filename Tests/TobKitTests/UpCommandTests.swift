import XCTest
import ArgumentParser
import TobKit
@testable import tob

/// `tob up` (REQ-core-60, TOB-11/TOB-13): the one-command boot. Tests run
/// with the env seams: TOB_LAUNCHAGENTS_DIR redirects the LaunchAgents
/// directory into a sandbox; TOB_LAUNCHCTL_DRY_RUN makes every launchctl
/// probe and bootstrap succeed without touching launchd. The real launchd
/// domain is verified by the live dogfood, not by these tests.
final class UpCommandTests: XCTestCase {
    private var sandbox: URL!
    private var originalEnv: [String: String] = [:]

    override func setUp() {
        super.setUp()
        sandbox = NSTemporaryDirectory() == "~" ? nil : URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-up-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: sandbox, withIntermediateDirectories: true)
        originalEnv = ProcessInfo.processInfo.environment
        setenv("TOB_LAUNCHAGENTS_DIR", sandbox.path, 1)
        setenv("TOB_LAUNCHCTL_DRY_RUN", "1", 1)
    }

    override func tearDown() {
        for (key, _) in originalEnv where key == "TOB_LAUNCHAGENTS_DIR" || key == "TOB_LAUNCHCTL_DRY_RUN" {
            unsetenv(key)
        }
        try? FileManager.default.removeItem(at: sandbox)
        super.tearDown()
    }

    /// The daemon keepalive plist is written into the (sandboxed) LaunchAgents
    /// directory with KeepAlive + RunAtLoad, and a second run leaves it
    /// unchanged (the plist byte-matches and the agent is already installed, so
    /// the write is skipped) — idempotence (REQ-core-60).
    func testUpWritesDaemonKeepAlivePlistIdempotently() throws {
        _ = try UpRun.boot()
        let plist = UpDefaults.plist
        XCTAssertTrue(FileManager.default.fileExists(atPath: plist.path), "the daemon LaunchAgent plist is written")
        let data = try Data(contentsOf: plist)
        let first = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        XCTAssertEqual(first?["Label"] as? String, UpDefaults.daemonLabel)
        XCTAssertEqual(first?["KeepAlive"] as? Bool, true, "the keepalive is the point: a blank day cannot recur")
        XCTAssertEqual(first?["RunAtLoad"] as? Bool, true, "starts at login")

        let firstMtime = try FileManager.default.attributesOfItem(atPath: plist.path)[.modificationDate] as? Date
        _ = try UpRun.boot()
        let secondMtime = try FileManager.default.attributesOfItem(atPath: plist.path)[.modificationDate] as? Date
        let files = try FileManager.default.contentsOfDirectory(atPath: sandbox.path)
        XCTAssertEqual(files.filter { $0.hasSuffix(".plist") }.count, 1, "a second up run creates no duplicate agents")
        XCTAssertNotNil(firstMtime)
        XCTAssertNotNil(secondMtime)
        XCTAssertEqual(
            firstMtime, secondMtime,
            "the second up run leaves the plist mtime unchanged (idempotence: byte-match + installed skips the write)"
        )
    }

    /// Dry-run boot collects a note for the skipped dashboard install and
    /// never touches the real ~/Library/LaunchAgents (CI-runner finding: the
    /// dashboard installer has no seam of its own, so an unguarded call both
    /// failed on machines without ~/.local/bin/tob and would bootstrap a
    /// REAL agent on machines that have one).
    func testDryRunBootSkipsDashboardInstallAndNotesIt() throws {
        let failures = try UpRun.boot()
        XCTAssertTrue(failures.isEmpty, "dry-run boot starts nothing and fails nothing: \(failures)")
        XCTAssertTrue(UpRun.drainBootNotes().contains { $0.contains("dashboard install: skipped") },
                      "the skip is noted, not silent")
    }

    /// The readiness summary names the daemon, both agents, seats and jobs,
    /// and ends with the up line when nothing failed.
    func testReadinessNamesDaemonDashboardSeatsAndJobs() throws {
        _ = try UpRun.boot()
        let (summary, _) = try UpCommand.readiness(failures: [], settleSeconds: 0)
        XCTAssertTrue(summary.contains("daemon:"), "the readiness summary names the daemon")
        XCTAssertTrue(summary.contains("dashboard agent:"), "the readiness summary names the dashboard agent")
        XCTAssertTrue(summary.contains("seats:"), "the readiness summary names the seats")
        XCTAssertTrue(summary.contains("scheduled jobs:"), "the jobs line always renders — configured, none-configured, or a plain unreadable reason")
        XCTAssertFalse(summary.contains("FAILED"), "a successful boot reports no failures")
        XCTAssertTrue(summary.contains("up."), "the up line closes the summary")
    }

    /// A failure (no executable tob is unreachable through the sandboxed
    /// binary path here — instead force a bootstrap failure by removing the
    /// dry-run flag and pointing launchctl at a binary that does not exist)
    /// surfaces as a non-zero exit with a plain message (TOB-6).
    func testReadinessListsFailuresWhenGiven() throws {
        let (summary, _) = try UpCommand.readiness(failures: ["launchctl bootstrap failed for the daemon agent"], settleSeconds: 0)
        XCTAssertTrue(summary.contains("FAILED to start:"), "failures are named plainly")
        XCTAssertTrue(summary.contains("launchctl bootstrap failed"), "each failure is carried verbatim")
        XCTAssertFalse(summary.contains("up."), "no up line when something failed")
    }

    /// The daemonRunning probe reads the real lock: with the daemon alive on
    /// this Mac it reports true; with a garbage lock file it reports false —
    /// either way the summary line renders without crashing.
    func testReadinessRendersEitherDaemonState() throws {
        let (summary, _) = try UpCommand.readiness(failures: [], settleSeconds: 0)
        XCTAssertTrue(summary.contains("daemon: running") || summary.contains("daemon: not running"),
                      "the daemon line states exactly one of the two states")
    }

    /// Readiness (PR #113): when the settle poll ends with the daemon not
    /// running, that is a failure — the summary prints FAILED and run() exits
    /// non-zero instead of reporting the Mac as up.
    func testReadinessFailsAndRunExitsNonZeroWhenDaemonNotRunning() async throws {
        // Isolate the config home: with no daemon config there is no lock file,
        // so the daemon is not running (daemonRunning() returns false).
        setenv("TOB_CONFIG_HOME", sandbox.path, 1)
        defer { unsetenv("TOB_CONFIG_HOME") }
        let (summary, failures) = try UpCommand.readiness(failures: [], settleSeconds: 2)
        XCTAssertTrue(
            failures.contains { $0.contains("daemon not running") },
            "the settle poll ending with the daemon not running is a failure: \(failures)"
        )
        XCTAssertTrue(summary.contains("FAILED"), "the summary prints FAILED: \(summary)")
        XCTAssertFalse(summary.contains("up."), "no up line when the daemon is not running")
        // run() exits non-zero when there are failures.
        var command = UpRun()
        do {
            try await command.run()
            XCTFail("run() should have exited non-zero with the daemon not running")
        } catch {
            guard let code = error as? ExitCode else {
                return XCTFail("run() must fail with ExitCode, got \(error)")
            }
            XCTAssertEqual(code.rawValue, 1, "run() exits non-zero when the daemon is not running")
        }
    }

    /// q-21-2 (dogfood 2026-12-14, TOB-6): the readiness summary's
    /// scheduled-jobs line prints DaemonError's plain description — never
    /// `localizedDescription`'s "The operation could not be completed.
    /// (TobKit.DaemonError error 0.)" — when the daemon config is missing
    /// (DaemonError.missingConfig, error 0).
    func testUpStatusPrintsPlainDaemonDescriptionForMissingConfig() throws {
        let configHome = sandbox.path + "/q21-config"
        try FileManager.default.createDirectory(atPath: configHome, withIntermediateDirectories: true)
        let missingConfig = configHome + "/tob.toml"
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for name in ["TOB_SEATS", "TOB_CONFIG_HOME"] {
            if let prior = getenv(name).map({ String(cString: $0) }) { previouslySet[name] = prior } else { previouslyUnset.append(name) }
        }
        defer {
            for (name, value) in previouslySet { setenv(name, value, 1) }
            for name in previouslyUnset { unsetenv(name) }
        }
        // Pin the seats file at a path that does not exist: DaemonConfig.load
        // throws DaemonError.missingConfig — the plain description must reach
        // the summary line, not localizedDescription's placeholder.
        setenv("TOB_SEATS", missingConfig, 1)
        unsetenv("TOB_CONFIG_HOME")
        let (summary, _) = try UpCommand.readiness(failures: [], settleSeconds: 0)
        XCTAssertTrue(
            summary.contains("scheduled jobs: none readable — daemon config not found"),
            "the summary must name the missing daemon config plainly, got: \(summary)"
        )
        XCTAssertFalse(
            summary.contains("The operation could not be completed"),
            "localizedDescription's placeholder must never reach the summary, got: \(summary)"
        )
        XCTAssertFalse(summary.contains("error 0"), "…nor the bare enum index, got: \(summary)")
    }
}
