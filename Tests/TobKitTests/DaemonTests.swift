import XCTest
import Foundation
@testable import TobKit

// MARK: - stub harness

/// A harness that records spawns and replays scripted outcomes (REQ-daemon-7:
/// the real runner is driven end to end, not just pure helpers).
final class StubHarness: Harness, @unchecked Sendable {
    typealias SessionID = String
    typealias TurnHandle = HarnessTurn
    typealias Transcript = HarnessTranscript
    typealias SpawnOptions = HarnessSpawnOptions

    struct Spawn: Equatable {
        let name: String?
        let task: String
        let cwd: URL?
        let template: String?
    }

    private let lock = NSLock()
    private var _spawns: [Spawn] = []
    private var outcomes: [Outcome]
    private var spawnError: Error?

    init(outcomes: [Outcome] = [.done], spawnError: Error? = nil) {
        self.outcomes = outcomes
        self.spawnError = spawnError
    }

    var spawns: [Spawn] {
        lock.lock(); defer { lock.unlock() }
        return _spawns
    }

    func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        if let spawnError { throw spawnError }
        lock.lock()
        _spawns.append(Spawn(name: name, task: task, cwd: cwd, template: options?.template))
        let index = _spawns.count - 1
        lock.unlock()
        return ("stub-session-\(index)", HarnessTurn(session: "stub-session-\(index)", turn: index))
    }

    func send(_ session: SessionID, text: String) throws -> TurnHandle {
        HarnessTurn(session: session, turn: nil)
    }

    func read(_ session: SessionID) throws -> Transcript {
        HarnessTranscript(sessionID: session, status: .done, text: "", complete: true, how: "stub")
    }

    func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        lock.lock(); defer { lock.unlock() }
        guard let index = turn.turn, index < outcomes.count else { return .done }
        return outcomes[index]
    }

    func ls() throws -> [SessionRef] { [] }
    func kill(_ session: SessionID) throws {}
}

// MARK: - tests

final class DaemonTests: XCTestCase {

    private var tempRoot: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-daemon-tests-\(UUID().uuidString)", isDirectory: true)
    }

    private func makeConfigFile(_ content: String) throws -> URL {
        let root = try? FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml")
        try content.write(to: url, atomically: true, encoding: .utf8)
        _ = root
        return url
    }

    private func env(withSeatsFile url: URL) -> [String: String] {
        ["TOB_SEATS": url.path]
    }

    private func today(atHour hour: Int, minute: Int) -> Date {
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "en_US_POSIX")
        let now = Date()
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now)!
    }

    // MARK: - scheduler (REQ-daemon-5)

    func testJobIsDueWhenItsTimePassedAndNotBefore() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        let before = today(atHour: 9, minute: 59)
        let at = today(atHour: 10, minute: 0)
        let after = today(atHour: 23, minute: 0)
        XCTAssertTrue(DaemonScheduler.dueJobs(now: before, jobs: [job], lastRuns: [:]).isEmpty)
        XCTAssertEqual(DaemonScheduler.dueJobs(now: at, jobs: [job], lastRuns: [:]).count, 1)
        XCTAssertEqual(DaemonScheduler.dueJobs(now: after, jobs: [job], lastRuns: [:]).count, 1)
    }

    func testJobDoesNotRerunOnTheSameDay() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        let ranAt = today(atHour: 10, minute: 0)
        let later = today(atHour: 18, minute: 0)
        let due = DaemonScheduler.dueJobs(now: later, jobs: [job], lastRuns: ["j": ranAt])
        XCTAssertTrue(due.isEmpty, "a job that already ran today is not due again")
    }

    func testMissedRunIsDueExactlyOnceOnNextStart() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today(atHour: 10, minute: 0))!
        let now = today(atHour: 15, minute: 0)
        // Daemon was down all day yesterday's window and this morning: due.
        XCTAssertEqual(DaemonScheduler.dueJobs(now: now, jobs: [job], lastRuns: ["j": yesterday]).count, 1)
        // After it runs today, it is not due again.
        XCTAssertTrue(DaemonScheduler.dueJobs(now: now, jobs: [job], lastRuns: ["j": now]).isEmpty)
    }

    func testMultipleJobsAreEvaluatedIndependently() {
        let a = DaemonJob(name: "a", seat: "s", schedule: "daily@08:00", cwd: "", task: "t")
        let b = DaemonJob(name: "b", seat: "s", schedule: "daily@22:00", cwd: "", task: "t")
        let now = today(atHour: 12, minute: 0)
        let due = DaemonScheduler.dueJobs(now: now, jobs: [a, b], lastRuns: [:])
        XCTAssertEqual(due.map { $0.name }, ["a"])
    }

    // MARK: - job validation (REQ-daemon-2)

    func testScheduleParsingAcceptsOnlyDailyForm() {
        XCTAssertEqual(DaemonJob(name: "j", seat: "s", schedule: "daily@09:05", cwd: "", task: "t").scheduleTime?.hour, 9)
        XCTAssertNil(DaemonJob(name: "j", seat: "s", schedule: "daily@25:00", cwd: "", task: "t").scheduleTime)
        XCTAssertNil(DaemonJob(name: "j", seat: "s", schedule: "hourly", cwd: "", task: "t").scheduleTime)
        XCTAssertNotNil(DaemonJob(name: "j", seat: "s", schedule: "daily@00:00", cwd: "", task: "t").validate() == nil ? "daily@00:00" : nil)
    }

    func testValidateNamesTheJobAndTheFix() {
        let job = DaemonJob(name: "notion-delta", seat: "", schedule: "daily@10:00", cwd: "", task: "t")
        let problem = job.validate()
        XCTAssertNotNil(problem)
        XCTAssertTrue(problem?.contains("notion-delta") == true)
        XCTAssertTrue(problem?.contains("seat") == true)
    }

    // MARK: - config loading

    func testLoadParsesDaemonSectionAndJobs() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "m"
        provider = "p"

        [daemon]
        tick_seconds = 45

        [[daemon.jobs]]
        name = "notion-delta"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = "~/Development/notion-intake"
        task = "file the deltas"
        """.write(to: file, atomically: true, encoding: .utf8)
        let config = try DaemonConfig.load(env: env(withSeatsFile: file))
        XCTAssertEqual(config.jobs.count, 1)
        XCTAssertEqual(config.jobs.first?.name, "notion-delta")
        XCTAssertEqual(config.jobs.first?.seat, "librarian")
        XCTAssertEqual(config.jobs.first?.schedule, "daily@10:00")
        XCTAssertEqual(config.tickSeconds, 45)
    }

    func testLoadRefusesAMissingFilePlainly() {
        let env = env(withSeatsFile: tempRoot.appendingPathComponent("nope.toml"))
        XCTAssertThrowsError(try DaemonConfig.load(env: env)) { error in
            guard case DaemonError.missingConfig = error else {
                return XCTFail("expected missingConfig, got \(error)")
            }
        }
    }

    func testLoadRefusesMalformedScheduleAndDuplicateNames() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let bad = dir.appendingPathComponent("bad.toml")
        try """
        [[daemon.jobs]]
        name = "j"
        seat = "s"
        schedule = "every-tuesday"
        cwd = ""
        task = "t"
        """.write(to: bad, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try DaemonConfig.load(env: env(withSeatsFile: bad)))

        let dup = dir.appendingPathComponent("dup.toml")
        try """
        [[daemon.jobs]]
        name = "j"
        seat = "s"
        schedule = "daily@10:00"
        cwd = ""
        task = "t"

        [[daemon.jobs]]
        name = "j"
        seat = "s"
        schedule = "daily@11:00"
        cwd = ""
        task = "t2"
        """.write(to: dup, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try DaemonConfig.load(env: env(withSeatsFile: dup)))
    }

    // MARK: - lock (REQ-daemon-3)

    func testLockRefusesALiveHolderAndReclaimsADeadOne() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let lockURL = dir.appendingPathComponent("daemon.lock")

        // Our own pid is alive: a second acquire must refuse.
        try String(ProcessInfo.processInfo.processIdentifier).write(to: lockURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try DaemonLock.acquire(url: lockURL)) { error in
            guard case DaemonError.lockHeld = error else {
                return XCTFail("expected lockHeld, got \(error)")
            }
        }

        // A dead pid's lock is reclaimed.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/echo")
        try process.run()
        process.waitUntilExit()
        let deadPid = process.processIdentifier
        try String(deadPid).write(to: lockURL, atomically: true, encoding: .utf8)
        let lock = try DaemonLock.acquire(url: lockURL)
        XCTAssertEqual(try String(contentsOf: lockURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
                       String(ProcessInfo.processInfo.processIdentifier))
        lock.release()
        XCTAssertFalse(FileManager.default.fileExists(atPath: lockURL.path))
    }

    func testLockOlderThanStaleWindowIsReclaimedEvenWithALivePid() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let lockURL = dir.appendingPathComponent("daemon.lock")
        try String(ProcessInfo.processInfo.processIdentifier).write(to: lockURL, atomically: true, encoding: .utf8)
        let old = Date().addingTimeInterval(-(DaemonLock.staleAfterSeconds + 3600))
        try FileManager.default.setAttributes([.modificationDate: old], ofItemAtPath: lockURL.path)
        let lock = try DaemonLock.acquire(url: lockURL)
        lock.release()
    }

    // MARK: - runner (REQ-daemon-1, -6)

    private func makeRunner(
        jobs: [DaemonJob],
        outcomes: [Outcome],
        env: [String: String] = [:]
    ) throws -> (DaemonRunner<StubHarness>, URL, URL) {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("daemon-state.json")
        let logURL = dir.appendingPathComponent("daemon.log")
        let config = DaemonConfig(jobs: jobs)
        let runner = DaemonRunner(config: config, harness: StubHarness(outcomes: outcomes), stateURL: stateURL, logURL: logURL, env: runnerEnv(in: dir, extra: env))
        return (runner, stateURL, logURL)
    }

    /// A sandboxed config home: a seats file declaring every job's seat with
    /// a complete binding, plus the provider it names — so the runner's real
    /// seat resolution runs end to end without touching the machine config.
    private func runnerEnv(in dir: URL, extra: [String: String]) -> [String: String] {
        let seatsFile = dir.appendingPathComponent("tob.toml")
        var seats = ""
        for name in extraSeatNames {
            seats += """
            [seats.\(name)]
            harness = "herdr"
            template = "vault-librarian"
            runtime = "pi"
            model = "omlx/m"
            provider = "test"

            """
        }
        try? seats.write(to: seatsFile, atomically: true, encoding: .utf8)
        let providers = dir.appendingPathComponent("providers.toml")
        try? "[providers.test]\n".write(to: providers, atomically: true, encoding: .utf8)
        var env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        for (k, v) in extra { env[k] = v }
        return env
    }

    /// Seat names the runner tests refer to, declared by runnerEnv.
    private var extraSeatNames: [String] { ["librarian", "s"] }

    func testRunnerSpawnsDueJobLogsOneLineAndRecordsState() throws {
        let job = DaemonJob(name: "notion-delta", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "secret task text")
        let (runner, stateURL, logURL) = try makeRunner(jobs: [job], outcomes: [.done])
        let now = today(atHour: 10, minute: 1)
        let results = try runner.runOnce(now: now)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.outcome, "done")

        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertEqual(log.components(separatedBy: "\n").filter { !$0.isEmpty }.count, 1)
        XCTAssertTrue(log.contains("job=notion-delta"))
        XCTAssertTrue(log.contains("outcome=done"))
        XCTAssertFalse(log.contains("secret task text"), "the log never carries task text (REQ-daemon-6)")

        let state = DaemonState.load(url: stateURL)
        XCTAssertEqual(state.lastRuns["notion-delta"], now)
        XCTAssertEqual(state.lastOutcomes["notion-delta"]?.outcome, "done")

        // The same day does not rerun.
        let again = try runner.runOnce(now: today(atHour: 18, minute: 0))
        XCTAssertTrue(again.isEmpty)
    }

    func testRunnerRecordsAFailedJobAndKeepsGoing() throws {
        let a = DaemonJob(name: "a", seat: "s", schedule: "daily@10:00", cwd: "", task: "ta")
        let b = DaemonJob(name: "b", seat: "s", schedule: "daily@10:00", cwd: "", task: "tb")
        let (runner, _, logURL) = try makeRunner(jobs: [a, b], outcomes: [.error("boom"), .done])
        let results = try runner.runOnce(now: today(atHour: 10, minute: 5))
        XCTAssertEqual(results.count, 2)
        XCTAssertEqual(results[0].outcome, "error")
        XCTAssertEqual(results[1].outcome, "done")
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("outcome=error"))
        XCTAssertTrue(log.contains("outcome=done"))
    }

    func testRunnerRefusesAnUnknownSeatWithAPlainDetail() throws {
        let job = DaemonJob(name: "j", seat: "no-such-seat", schedule: "daily@10:00", cwd: "", task: "t")
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let emptySeats = dir.appendingPathComponent("empty.toml")
        try "".write(to: emptySeats, atomically: true, encoding: .utf8)
        let (runner, _, _) = try makeRunner(jobs: [job], outcomes: [.done], env: ["TOB_SEATS": emptySeats.path])
        let results = try runner.runOnce(now: today(atHour: 10, minute: 5))
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.outcome, "error")
        XCTAssertTrue(results.first?.detail?.contains("no-such-seat") == true)
    }

    // MARK: - state round trip

    func testStateRoundTripPreservesRunsAndOutcomes() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("state.json")
        let now = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded()) // ISO-8601 whole seconds
        var state = DaemonState()
        state.lastRuns["j"] = now
        state.lastOutcomes["j"] = DaemonRunRecord(at: now, outcome: "done")
        try state.save(url: url)
        let loaded = DaemonState.load(url: url)
        XCTAssertEqual(loaded.lastRuns["j"], now)
        XCTAssertEqual(loaded.lastOutcomes["j"]?.outcome, "done")
    }
}