import XCTest
import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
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
    private var _kills: [String] = []
    private var killError: Error?
    private var outcomes: [Outcome]
    private var spawnError: Error?
    private var waitError: Error?
    private var _liveSessions: [SessionRef]

    init(outcomes: [Outcome] = [.done], spawnError: Error? = nil, killError: Error? = nil, waitError: Error? = nil, liveSessions: [SessionRef] = []) {
        self.outcomes = outcomes
        self.spawnError = spawnError
        self.killError = killError
        self.waitError = waitError
        self._liveSessions = liveSessions
    }

    /// Sessions the stub reports live (used by the daemon's reap-before-spawn pin).
    func setLiveSessions(_ refs: [SessionRef]) {
        lock.lock(); defer { lock.unlock() }
        _liveSessions = refs
    }

    var liveSessions: [SessionRef] {
        lock.lock(); defer { lock.unlock() }
        return _liveSessions
    }

    var kills: [String] {
        lock.lock(); defer { lock.unlock() }
        return _kills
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
        if let waitError { throw waitError }
        lock.lock(); defer { lock.unlock() }
        guard let index = turn.turn, index < outcomes.count else { return .done }
        return outcomes[index]
    }

    func ls() throws -> [SessionRef] { liveSessions }

    func kill(_ session: SessionID) throws {
        lock.lock()
        _kills.append(session)
        lock.unlock()
        if let killError { throw killError }
    }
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

    /// q-3 finding 1 root cause B: a catch-up run stamped with its real
    /// finish time can land BEFORE the slot it was for — the slot, not the
    /// finish time, must decide "already done", or the next tick double-fires.
    func testSlotRecordedBeforeItsSlotDoesNotDoubleFire() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        // The run finished at 09:55 but was FOR today's 10:00 slot.
        let finished = today(atHour: 9, minute: 55)
        let slot = today(atHour: 10, minute: 0)
        let atSlot = today(atHour: 10, minute: 0)
        // Without a slot (old state), the finish time at 09:55 < fire 10:00
        // would double-fire at 10:00 — the bug.
        XCTAssertEqual(DaemonScheduler.dueJobs(now: atSlot, jobs: [job], lastRuns: ["j": finished]).count, 1,
                       "old state without slots keeps the old behaviour")
        // With the slot recorded, it does not fire again.
        XCTAssertTrue(DaemonScheduler.dueJobs(now: atSlot, jobs: [job], lastRuns: ["j": finished], lastSlots: ["j": slot]).isEmpty,
                      "a run whose recorded slot is today's 10:00 is done for today")
    }

    /// The slot equality boundary: a run recorded exactly AT the slot is done.
    func testSlotExactlyAtTheSlotIsDone() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        let slot = today(atHour: 10, minute: 0)
        XCTAssertTrue(DaemonScheduler.dueJobs(now: today(atHour: 12, minute: 0), jobs: [job], lastRuns: [:], lastSlots: ["j": slot]).isEmpty)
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
        // validate() returns the bare reason; callers attach the job name once.
        XCTAssertTrue(problem?.contains("seat") == true)
        XCTAssertFalse(problem?.contains("notion-delta") == true)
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

    // MARK: - reap-before-spawn (REQ-daemon-reap-1, DAEMON-9/DAEMON-10)

    /// The seed session the stub reports live under the daemon's spawn name:
    /// the collision the 2026-12-10..13 spawn-failed run came from.
    private func staleSession(forSeat seat: String) -> SessionRef {
        SessionRef(address: "t-stale-\(seat)", state: "live", name: "tob-\(seat)", template: nil)
    }

    func testRunnerReapsAStillLiveSessionUnderTheSpawnNameBeforeSpawning() throws {
        let job = DaemonJob(name: "night-dogfood", seat: "librarian", schedule: "daily@02:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done])
        harness.setLiveSessions([staleSession(forSeat: "librarian")])
        let results = try runner.runOnce(now: today(atHour: 2, minute: 1))
        XCTAssertEqual(results.first?.outcome, "done")
        // AC1: the stale session was killed first (before the spawn; the runner's
        // post-job teardown of its own session follows).
        XCTAssertEqual(harness.kills.first, "t-stale-librarian")
        XCTAssertEqual(harness.spawns.count, 1)
        XCTAssertEqual(harness.spawns.first?.name, "tob-librarian")
    }

    func testRunnerSpawnsDirectlyWhenNoSessionHoldsTheSpawnName() throws {
        let job = DaemonJob(name: "night-dogfood", seat: "librarian", schedule: "daily@02:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done])
        // A live session with a DIFFERENT name must not be touched (AC1's negative).
        harness.setLiveSessions([SessionRef(address: "t-other", state: "live", name: "other-name", template: nil)])
        let results = try runner.runOnce(now: today(atHour: 2, minute: 1))
        XCTAssertEqual(results.first?.outcome, "done")
        // The other-name session is never touched (AC1's negative); the only kill
        // is the runner's own post-job teardown.
        XCTAssertTrue(!harness.kills.contains("t-other"))
        XCTAssertEqual(harness.spawns.count, 1)
    }

    func testRunnerSettlesSlotErrorWhenTheReapFailsAndStillSpawnsNot() throws {
        let job = DaemonJob(name: "night-dogfood", seat: "librarian", schedule: "daily@02:00", cwd: "", task: "t")
        let (runner, stateURL, logURL, harness) = try makeRunner(jobs: [job], outcomes: [.done], killError: HarnessError.hcExitedNonZero(executable: "hc", exitCode: 1, output: "{\"kind\":\"permission\"}"))
        harness.setLiveSessions([staleSession(forSeat: "librarian")])
        let results = try runner.runOnce(now: today(atHour: 2, minute: 1))
        // AC2: reap failure settles the slot error with the sanitized reason, no crash.
        XCTAssertEqual(results.first?.outcome, "error")
        XCTAssertEqual(results.first?.reason, "spawn-failed")
        XCTAssertTrue((results.first?.detail?.contains("hc exited 1")) == true)
        XCTAssertTrue((results.first?.detail?.contains("permission")) == true)
        // Sanitization's negative: the raw hc output never reaches the detail.
        XCTAssertTrue((results.first?.detail?.contains("{")) != true)
        XCTAssertEqual(harness.kills, ["t-stale-librarian"])
        // The spawn never ran: the name is still held.
        XCTAssertTrue(harness.spawns.isEmpty)
        // The state records the error and the log carries the machine-side line.
        let state = try String(contentsOf: stateURL, encoding: .utf8)
        XCTAssertTrue(state.contains("\"outcome\":\"error\""))
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("spawn-failed"))
    }

    func testRunnerReapsEveryStaleSessionUnderTheSpawnNameBeforeSpawning() throws {
        let job = DaemonJob(name: "night-dogfood", seat: "librarian", schedule: "daily@02:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done])
        // Two stale refs under the same spawn name: the reap loop covers both.
        harness.setLiveSessions([
            staleSession(forSeat: "librarian"),
            SessionRef(address: "t-stale-librarian-2", state: "live", name: "tob-librarian", template: nil),
        ])
        let results = try runner.runOnce(now: today(atHour: 2, minute: 1))
        XCTAssertEqual(results.first?.outcome, "done")
        XCTAssertTrue(harness.kills.contains("t-stale-librarian"))
        XCTAssertTrue(harness.kills.contains("t-stale-librarian-2"))
        XCTAssertEqual(harness.spawns.count, 1)
    }

    // MARK: - runner (REQ-daemon-1, -6)

    private func makeRunner(
        jobs: [DaemonJob],
        outcomes: [Outcome],
        env: [String: String] = [:],
        spawnError: Error? = nil,
        killError: Error? = nil,
        waitError: Error? = nil
    ) throws -> (DaemonRunner<StubHarness>, URL, URL, StubHarness) {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("daemon-state.json")
        let logURL = dir.appendingPathComponent("daemon.log")
        let config = DaemonConfig(jobs: jobs)
        let harness = StubHarness(outcomes: outcomes, spawnError: spawnError, killError: killError, waitError: waitError)
        let runner = DaemonRunner(config: config, harness: harness, stateURL: stateURL, logURL: logURL, env: runnerEnv(in: dir, extra: env))
        return (runner, stateURL, logURL, harness)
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
        let (runner, stateURL, logURL, _) = try makeRunner(jobs: [job], outcomes: [.done])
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
        // The recorded run time is the real finish time (q-3 finding 1), not
        // the tick's start — a synthetic future tick records a real earlier
        // finish, so only presence is pinned here.
        XCTAssertNotNil(state.lastRuns["notion-delta"])
        XCTAssertEqual(state.lastOutcomes["notion-delta"]?.outcome, "done")
        // The run records the slot it was for: today's 10:00 slot.
        XCTAssertEqual(state.lastOutcomes["notion-delta"]?.slot, today(atHour: 10, minute: 0))

        // The same day does not rerun.
        let again = try runner.runOnce(now: today(atHour: 18, minute: 0))
        XCTAssertTrue(again.isEmpty)
    }

    func testRunnerRecordsAFailedJobAndKeepsGoing() throws {
        let a = DaemonJob(name: "a", seat: "s", schedule: "daily@10:00", cwd: "", task: "ta")
        let b = DaemonJob(name: "b", seat: "s", schedule: "daily@10:00", cwd: "", task: "tb")
        let (runner, _, logURL, _) = try makeRunner(jobs: [a, b], outcomes: [.error("boom"), .done])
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
        let (runner, _, _, _) = try makeRunner(jobs: [job], outcomes: [.done], env: ["TOB_SEATS": emptySeats.path])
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

    // MARK: - review regressions (corvid-agent PR review, 2026-12-05)

    func testReleaseDoesNotDeleteASuccessorLock() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let lockURL = dir.appendingPathComponent("daemon.lock")
        let lock = try DaemonLock.acquire(url: lockURL)
        // A successor took over the file (its PID now names it).
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/echo")
        try process.run()
        process.waitUntilExit()
        let deadPid = process.processIdentifier
        try String(deadPid).write(to: lockURL, atomically: true, encoding: .utf8)
        lock.release()
        XCTAssertTrue(FileManager.default.fileExists(atPath: lockURL.path),
                      "releasing must not delete a lock that names another process")
    }

    func testRefreshKeepsALiveLockFromLookingStale() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let lockURL = dir.appendingPathComponent("daemon.lock")
        let lock = try DaemonLock.acquire(url: lockURL)
        // Age the lock past the stale window, then refresh it the way the
        // resident loop does every tick: it must stay holdable and refuse others.
        try FileManager.default.setAttributes(
            [.modificationDate: Date().addingTimeInterval(-(DaemonLock.staleAfterSeconds + 60))],
            ofItemAtPath: lockURL.path)
        lock.refresh()
        XCTAssertThrowsError(try DaemonLock.acquire(url: lockURL)) { error in
            guard case DaemonError.lockHeld = error else {
                return XCTFail("expected lockHeld, got \(error)")
            }
        }
    }

    func testCatchUpFiresForTheMostRecentMissedSlotBeforeTodaysTime() {
        let job = DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")
        let calendar = Calendar.current
        let base = today(atHour: 10, minute: 0)
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: base)!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: base)!
        let earlyMorning = today(atHour: 8, minute: 0)
        // Down at yesterday's slot, restarted at 08:00: yesterday's slot is due now.
        XCTAssertEqual(
            DaemonScheduler.dueJobs(now: earlyMorning, jobs: [job], lastRuns: ["j": twoDaysAgo]).count, 1)
        // Yesterday's slot already ran: nothing due before today's 10:00.
        XCTAssertTrue(
            DaemonScheduler.dueJobs(now: earlyMorning, jobs: [job], lastRuns: ["j": yesterday]).isEmpty)
        // After the 08:00 catch-up, today's 10:00 slot is still due at 10:30.
        XCTAssertEqual(
            DaemonScheduler.dueJobs(now: today(atHour: 10, minute: 30), jobs: [job], lastRuns: ["j": earlyMorning]).count, 1)
    }

    func testLogLineCarriesNoSeatOutputAndStaysOneLine() {
        let result = DaemonJobResult(
            job: "j", seat: "s", schedule: "daily@10:00", outcome: "message",
            detail: "secret task text\nsecond line")
        let line = result.logLine()
        XCTAssertFalse(line.contains("\n"), "one line per run")
        XCTAssertFalse(line.contains("secret"), "seat output never reaches the log")
        XCTAssertTrue(line.contains("schedule=daily@10:00"))
        XCTAssertEqual(result.detail, "secret task text second line", "detail is sanitized, state-only")
    }

    func testDetailIsBounded() {
        let long = String(repeating: "x", count: 500)
        let result = DaemonJobResult(
            job: "j", seat: "s", schedule: "daily@10:00", outcome: "error",
            reason: "wait-failed", detail: long)
        XCTAssertEqual(result.detail?.count, 201, "200 chars plus the ellipsis")
    }

    func testLoadRefusesUnnamedTablesBadTickAndTypoTables() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        func expect(_ content: String, _ check: (DaemonError) -> Bool, _ file: String) throws {
            let url = dir.appendingPathComponent(file)
            try content.write(to: url, atomically: true, encoding: .utf8)
            XCTAssertThrowsError(try DaemonConfig.load(env: env(withSeatsFile: url))) { error in
                guard let daemonError = error as? DaemonError else {
                    return XCTFail("expected a DaemonError, got \(error)")
                }
                XCTAssertTrue(check(daemonError), "error case mismatch: \(daemonError)")
            }
        }

        try expect("""
        [[daemon.jobs]]
        seat = "s"
        schedule = "daily@10:00"
        cwd = ""
        task = "t"
        """, { if case DaemonError.invalidJob("(unnamed job table)", _) = $0 { return true }; return false }, "unnamed.toml")

        try expect("""
        [[daemons.jobs]]
        name = "j"
        seat = "s"
        schedule = "daily@10:00"
        cwd = ""
        task = "t"
        """, { if case DaemonError.invalidSection = $0 { return true }; return false }, "typo.toml")

        try expect("[daemon]\ntick_seconds = \"abc\"", { if case DaemonError.invalidSection = $0 { return true }; return false }, "tick-abc.toml")

        try expect("""
        [daemon]
        tick_seconds = 2

        [[daemon.jobs]]
        name = "j"
        seat = "s"
        schedule = "daily@10:00"
        cwd = ""
        task = "t"
        """, { if case DaemonError.invalidSection = $0 { return true }; return false }, "tick-small.toml")
    }

    // MARK: - REQ-daemon-8: the daemon owns its job terminals

    /// After a settled run (any outcome) the daemon kills the spawned session,
    /// so the seat's fixed spawn name is free for the next run. Live finding
    /// 2026-12-12: a herdr terminal stays alive after its turn finishes, so a
    /// fixed-name spawn without cleanup runs once per seat — ever.
    func testRunnerKillsTheJobTerminalAfterTheRunSettles() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done])
        _ = try runner.runOnce(now: today(atHour: 10, minute: 1))
        XCTAssertEqual(harness.kills, ["stub-session-0"], "the spawned session is killed after the run settles")
    }

    func testRunnerKillsAfterAnErrorOutcomeToo() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.error("boom")])
        let results = try runner.runOnce(now: today(atHour: 10, minute: 1))
        XCTAssertEqual(results.first?.outcome, "error")
        XCTAssertEqual(harness.kills, ["stub-session-0"], "an error outcome still cleans up the terminal")
    }

    func testAKillFailureNeverChangesTheRecordedOutcome() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let (runner, _, logURL, _) = try makeRunner(jobs: [job], outcomes: [.done], killError: HarnessError.hcExitedNonZero(executable: "hc", exitCode: 1, output: "busy"))
        let results = try runner.runOnce(now: today(atHour: 10, minute: 1))
        XCTAssertEqual(results.first?.outcome, "done", "a best-effort kill failure is swallowed")
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("outcome=done"), "the log records the wait's outcome, not the kill failure")
    }

    func testRunnerKillsAfterSpawnSucceedsButWaitFails() throws {
        // REQ-daemon-8: the wait-failure path (timeout, harness error) still
        // kills the spawned session — the next run needs the name, and a
        // timed-out nightly job must not run forever. The stub throws from
        // wait via the injectable waitError.
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done], waitError: HarnessError.hcExitedNonZero(executable: "hc", exitCode: 124, output: "timeout"))
        let results = try runner.runOnce(now: today(atHour: 10, minute: 1))
        XCTAssertEqual(results.first?.outcome, "error")
        XCTAssertEqual(results.first?.reason, "wait-failed")
        XCTAssertEqual(harness.kills, ["stub-session-0"], "the wait-failure path still kills the session")
    }

    /// REQ-daemon-8: a seat refusal writes the same kind of one sanitized
    /// stderr line — and neither the line nor the detail carries task text,
    /// even for error types whose description embeds the spawn arguments.
    func testSeatRefusalWritesSanitizedStderrLine() throws {
        let job = DaemonJob(name: "j", seat: "no-such-seat", schedule: "daily@10:00", cwd: "", task: "secret task text")
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let emptySeats = dir.appendingPathComponent("empty.toml")
        try "".write(to: emptySeats, atomically: true, encoding: .utf8)
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done], env: ["TOB_SEATS": emptySeats.path])
        let stderr = try captureStandardError {
            _ = try runner.runOnce(now: today(atHour: 10, minute: 1))
        }
        XCTAssertTrue(stderr.contains("job j"))
        XCTAssertTrue(stderr.contains("seat-unresolved"))
        XCTAssertFalse(stderr.contains("secret task text"))
        XCTAssertEqual(harness.kills.isEmpty, true, "nothing was spawned, so nothing is killed")
    }

    /// REQ-daemon-6: a malformed seats-config line's text never reaches the
    /// stderr line or the state detail — it could carry credential-adjacent
    /// material. The line NUMBER is kept so the operator can find it.
    func testMalformedConfigLineContentIsRedactedFromRefusalOutput() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let badSeats = dir.appendingPathComponent("bad.toml")
        try "not a key line secret-token-abc\n".write(to: badSeats, atomically: true, encoding: .utf8)
        let (runner, stateURL, _, _) = try makeRunner(jobs: [job], outcomes: [.done], env: ["TOB_SEATS": badSeats.path])
        let stderr = try captureStandardError {
            _ = try runner.runOnce(now: today(atHour: 10, minute: 1))
        }
        XCTAssertTrue(stderr.contains("seat-unresolved"), "the refusal is still recorded")
        XCTAssertTrue(stderr.contains("content redacted"), "the line number is named")
        XCTAssertTrue(stderr.contains("line 1"), "the line number is retained for the operator")
        XCTAssertFalse(stderr.contains("secret-token-abc"), "the config line's text is redacted from stderr")
        let state = try String(contentsOf: stateURL, encoding: .utf8)
        XCTAssertFalse(state.contains("secret-token-abc"), "the config line's text is redacted from the state detail")
    }

    /// The decodingFailed case's description embeds the full spawn arguments
    /// (task text + cwd); the sanitized line and detail must carry neither.
    func testDecodingFailureLeaksNeitherTaskTextNorArguments() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "/secret/cwd", task: "secret task text")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done], spawnError: HarnessError.decodingFailed(executable: "hc", arguments: ["run", "--name", "tob-librarian", "secret task text", "--cwd", "/secret/cwd"], output: "junk"))
        let stderr = try captureStandardError {
            _ = try runner.runOnce(now: today(atHour: 10, minute: 1))
        }
        XCTAssertTrue(stderr.contains("spawn-failed"))
        XCTAssertFalse(stderr.contains("secret task text"), "the arguments are never echoed")
        XCTAssertFalse(stderr.contains("/secret/cwd"), "the cwd is never echoed")
        XCTAssertFalse(stderr.contains("junk"), "raw output is never echoed")
        XCTAssertTrue(stderr.contains("could not decode"))
        XCTAssertEqual(harness.kills.isEmpty, true)
    }

    /// REQ-daemon-8: a spawn-failed run writes ONE sanitized machine-side line
    /// to stderr — job + reason, never task text. Captured via fd redirection
    /// so the pin sees exactly what launchd's StandardErrorPath would.
    func testSpawnFailureWritesOneSanitizedStderrLine() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "secret task text")
        let (runner, _, _, _) = try makeRunner(jobs: [job], outcomes: [.done], spawnError: HarnessError.hcExitedNonZero(executable: "hc", exitCode: 1, output: "{\"kind\":\"name_taken\"}"))
        let stderr = try captureStandardError {
            _ = try runner.runOnce(now: today(atHour: 10, minute: 1))
        }
        XCTAssertTrue(stderr.contains("job j"), "the line names the job")
        XCTAssertTrue(stderr.contains("spawn-failed"), "the line names the reason class")
        XCTAssertTrue(stderr.contains("name_taken"), "the sanitized harness error text is carried")
        XCTAssertFalse(stderr.contains("secret task text"), "the line never carries task text")
        XCTAssertEqual(stderr.components(separatedBy: "\n").filter { $0.contains("tob daemon:") }.count, 1, "exactly one machine-side line")
    }

    /// Redirects the process stderr (fd 2) to a temp file for the body, then
    /// restores it and returns what was written. (tempRoot is randomized per
    /// access, so the capture file's directory is pinned once and created.)
    private func captureStandardError(_ body: () throws -> Void) rethrows -> String {
        let root = tempRoot
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let path = root.appendingPathComponent("stderr-capture.txt").path
        let fd = FileHandle.standardError.fileDescriptor
        let saved = dup(fd)
        let new = open(path, O_CREAT | O_WRONLY | O_TRUNC, 0o644)
        dup2(new, fd)
        defer {
            flushStandardError()
            dup2(saved, fd)
            close(saved)
            close(new)
        }
        try body()
        let data = FileManager.default.contents(atPath: path) ?? Data()
        return String(data: data, encoding: .utf8) ?? ""
    }

    func testSpawnFailureKillsNothingAndRecordsTheReason() throws {
        // REQ-daemon-8: nothing was spawned, so nothing is killed; the outcome
        // and reason class are still recorded for the state file and log.
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "secret task text")
        let (runner, _, _, harness) = try makeRunner(jobs: [job], outcomes: [.done], spawnError: HarnessError.hcExitedNonZero(executable: "hc", exitCode: 1, output: "{\"kind\":\"name_taken\"}"))
        let results = try runner.runOnce(now: today(atHour: 10, minute: 1))
        XCTAssertEqual(results.first?.outcome, "error")
        XCTAssertEqual(results.first?.reason, "spawn-failed")
        XCTAssertTrue(harness.kills.isEmpty, "nothing was spawned, so nothing is killed")
        XCTAssertTrue(harness.spawns.isEmpty)
    }

    func testCorruptStateIsReportedAndRecoverable() throws {
        let job = DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")
        let (runner, stateURL, logURL, _) = try makeRunner(jobs: [job], outcomes: [.done])
        try "not json at all".write(to: stateURL, atomically: true, encoding: .utf8)
        let now = today(atHour: 10, minute: 5)
        let results = try runner.runOnce(now: now)
        XCTAssertEqual(results.count, 1)
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("state-corrupt"))
        XCTAssertTrue(log.contains("starting-fresh"))
        let state = DaemonState.load(url: stateURL)
        XCTAssertNotNil(state.lastRuns["j"], "state recovers and records the run (the stamp is the real finish time, not the tick's start)")
    }

    // MARK: - DaemonCore (handler-level, TOB-9)

    func testStateDirectoryDefaultsUnderResolvedHomeAndHonorsOverride() {
        let home = tempRoot
        let env = ["HOME": home.path]
        XCTAssertEqual(
            DaemonCore.stateDirectoryURL(env: env, config: nil).path,
            home.appendingPathComponent(".local/state/tob").path)
        let config = DaemonConfig(jobs: [], stateDirectory: "/tmp/custom-state")
        XCTAssertEqual(DaemonCore.stateDirectoryURL(env: env, config: config).path, "/tmp/custom-state")
        // A custom TOB_CONFIG_HOME must NOT relocate state.
        let weird = ["HOME": home.path, "TOB_CONFIG_HOME": "/tmp/weird-config"]
        XCTAssertEqual(
            DaemonCore.stateDirectoryURL(env: weird, config: nil).path,
            home.appendingPathComponent(".local/state/tob").path)
    }

    func testValidationProblemsPrefixJobNameExactlyOnce() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seats = dir.appendingPathComponent("empty.toml")
        try "".write(to: seats, atomically: true, encoding: .utf8)
        let job = DaemonJob(name: "j", seat: "nope", schedule: "daily@10:00", cwd: "", task: "t")
        let config = DaemonConfig(jobs: [job])
        let problems = DaemonCore.validationProblems(config: config, env: env(withSeatsFile: seats))
        XCTAssertEqual(problems.count, 1)
        XCTAssertTrue(problems[0].hasPrefix("job j: "))
        XCTAssertFalse(problems[0].contains("job j: job j:"))
    }

    func testSeatsFileOverrideResolvesProvidersFromTheConfigHome() throws {
        // The daemon hint points people at TOB_SEATS; the override must reach
        // the seat resolver while the providers table still comes from the
        // config home (the old code reused the override as the providers path
        // and refused every job).
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("roster.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "notion-delta"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "file the deltas"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env = ["TOB_SEATS": seatsFile.path, "TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        XCTAssertEqual(config.jobs.count, 1)
        XCTAssertTrue(
            DaemonCore.validationProblems(config: config, env: env).isEmpty,
            "a valid roster via the override must validate against the config home's providers")
        let results = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.done]),
            stateURL: dir.appendingPathComponent("daemon-state.json"),
            logURL: dir.appendingPathComponent("daemon.log"),
            lockURL: dir.appendingPathComponent("daemon.lock"),
            now: today(atHour: 10, minute: 5))
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.outcome, "done")
    }

    func testRunDueEndToEndWithStubHarness() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "notion-delta"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "file the deltas"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        XCTAssertEqual(config.jobs.count, 1)

        let stateURL = dir.appendingPathComponent("daemon-state.json")
        let logURL = dir.appendingPathComponent("daemon.log")
        let lockURL = dir.appendingPathComponent("daemon.lock")
        let now = today(atHour: 10, minute: 5)
        let results = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.done]),
            stateURL: stateURL, logURL: logURL, lockURL: lockURL, now: now)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.outcome, "done")
        XCTAssertFalse(FileManager.default.fileExists(atPath: lockURL.path), "lock released")

        // Same day: nothing due. Log: one clean line, no task text.
        let again = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.done]),
            stateURL: stateURL, logURL: logURL, lockURL: lockURL,
            now: today(atHour: 18, minute: 0))
        XCTAssertTrue(again.isEmpty)
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("job=notion-delta"))
        XCTAssertTrue(log.contains("schedule=daily@10:00"))
        XCTAssertFalse(log.contains("file the deltas"))
    }

    func testStatusTableListsJobsWithLastRun() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        let now = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded())
        var state = DaemonState()
        state.lastRuns["j"] = now
        state.lastOutcomes["j"] = DaemonRunRecord(at: now, outcome: "done")
        try state.save(url: stateURL)
        let config = DaemonConfig(jobs: [DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")])
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertTrue(table.contains("j"))
        XCTAssertTrue(table.contains("daily@10:00"))
        XCTAssertTrue(table.contains("done"))
    }

    // MARK: - idempotent daemon auto-start (REQ-core-54)

    /// T3: `DaemonHandle.ensureRunning` starts the daemon on demand when the
    /// socket is absent, and a second start is a no-op that exits 0 — two
    /// concurrent ensures converge on exactly one daemon (the daemon's own
    /// lock is the final guard against duplicates; a losing start exits 0).
    func testDaemonHandleStartsAndTwoConcurrentEnsuresStartOneDaemon() throws {
        guard let binary = realTobBinary else {
            fatalError("the built tob binary is not next to the xctest bundle")
        }
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let tomlDir = dir.appendingPathComponent(".config/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: tomlDir, withIntermediateDirectories: true)
        // A short state directory: the daemon-rune socket path is bounded to
        // 104 bytes by the Unix socket, and the test temp directories exceed it.
        let stateDir = "/tmp/tbd-\(UUID().uuidString.prefix(8))"
        try FileManager.default.createDirectory(atPath: stateDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: stateDir) }
        try """
        [daemon]
        tick_seconds = 30
        state_directory = "\(stateDir)"
        """.write(to: tomlDir.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        // Point the daemon at the test's config via TOB_CONFIG_HOME: configHome
        // falls back to the process HOME, so without this the daemon would read
        // the real user's tob.toml (no [daemon] section) and its socket would
        // land in the long temp-home default state directory (the socket path
        // is bounded to 104 bytes, and the test temp directories exceed it).
        let env: [String: String] = ["HOME": dir.path, "TOB_CONFIG_HOME": tomlDir.path]
        let config = try DaemonConfig.load(env: env)
        let socketURL = DaemonCore.runeSocketURL(env: env, config: config)
        let lockURL = DaemonCore.lockFileURL(env: env, config: config)
        let logURL = dir.appendingPathComponent("daemon.log", isDirectory: false)

        let handle = DaemonHandle(socketURL: socketURL, env: env, binaryURL: binary, logURL: logURL, waitSeconds: 20)
        XCTAssertFalse(handle.isRunning(), "the daemon must be absent before the first ensure")

        // Two concurrent ensures: each starts the daemon when absent; the
        // daemon's lock is the final guard against duplicates.
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global().async {
            _ = handle.ensureRunning()
            group.leave()
        }
        group.enter()
        DispatchQueue.global().async {
            _ = handle.ensureRunning()
            group.leave()
        }
        group.wait()
        XCTAssertTrue(handle.isRunning(), "after the concurrent ensures the daemon is serving")

        // The lock names exactly one live daemon: the second start lost the
        // race and exited 0 as a no-op, not as a second resident process.
        guard let pid = DaemonLock.heldPid(at: lockURL) else {
            return XCTFail("the daemon lock must name a pid after the ensures")
        }
        XCTAssertTrue(DaemonLock.isAlive(pid), "the daemon named by the lock must be alive")

        // A direct second start on the running daemon is the no-op exit 0.
        let (status, stdout, stderr) = try runRealCommand(["daemon", "run"], environment: env)
        XCTAssertEqual(status, 0, "a second start on the running daemon must exit 0; stderr: \(stderr)")
        XCTAssertTrue(stdout.contains("already running"), "the no-op start names the running daemon: \(stdout)")
        // The lock still names the first daemon: the no-op did not replace it.
        XCTAssertEqual(DaemonLock.heldPid(at: lockURL), pid, "the no-op start must not replace the lock holder")

        // Clean up: stop the daemon the test started.
        kill(Int32(pid), SIGTERM)
        while DaemonLock.isAlive(pid) {
            Thread.sleep(forTimeInterval: 0.05)
        }
        XCTAssertFalse(handle.isRunning(), "the stopped daemon must not serve")
    }

    /// T3: the auto-start degrades plainly when the daemon cannot come up —
    /// `ensureRunning` returns false and never hangs past its bound (a
    /// config refusal exits the daemon early, so the socket never appears).
    func testDaemonHandleEnsureRunningReturnsFalseWhenTheDaemonRefusesAndStopsAtTheBound() throws {
        guard let binary = realTobBinary else {
            fatalError("the built tob binary is not next to the xctest bundle")
        }
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let tomlDir = dir.appendingPathComponent(".config/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: tomlDir, withIntermediateDirectories: true)
        try """
        [daemon]
        tick_seconds = abc
        """.write(to: tomlDir.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["HOME": dir.path, "TOB_CONFIG_HOME": tomlDir.path]
        let config = try? DaemonConfig.load(env: env)
        let socketURL = DaemonCore.runeSocketURL(env: env, config: config)
        let logURL = dir.appendingPathComponent("daemon.log", isDirectory: false)

        let handle = DaemonHandle(socketURL: socketURL, env: env, binaryURL: binary, logURL: logURL, waitSeconds: 3)
        let started = handle.ensureRunning()
        XCTAssertFalse(started, "a daemon that refuses its config must not come up")
        XCTAssertFalse(handle.isRunning(), "the refused daemon must not be serving")
    }

    /// q-3 finding 1: a job in flight reads "running since …", never a false
    /// "never" (the facts roll-up read "never" for a job mid-run).
    func testStatusTableShowsRunningSinceForAnInFlightJob() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        let started = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded())
        var state = DaemonState()
        state.running["j"] = started
        try state.save(url: stateURL)
        let config = DaemonConfig(jobs: [DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")])
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertTrue(table.contains("running since"), "an in-flight job is never rendered as \"never\": \(table)")
        XCTAssertTrue(table.contains("running"), "the outcome column says running, not -: \(table)")
    }


    /// PR-#114 review blocker 1: a state file written before in-flight
    /// markers existed must still decode — a strict decode classified the
    /// whole state corrupt and re-fired every daily job.
    func testStateFromBeforeRunningMarkersStillLoads() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        try """
        {"lastOutcomes":{"j":{"at":"2026-12-09T10:00:00Z","outcome":"done"}},"lastRuns":{"j":"2026-12-09T10:00:00Z"}}
        """.write(to: stateURL, atomically: true, encoding: .utf8)
        switch DaemonState.loadClassified(url: stateURL) {
        case .loaded(let state):
            XCTAssertTrue(state.running.isEmpty, "no running key decodes as an empty marker map")
            XCTAssertNil(state.lastOutcomes["j"]?.slot, "old records have no slot; the due check falls back to run time")
            XCTAssertEqual(state.lastOutcomes["j"]?.outcome, "done")
        default:
            XCTFail("pre-marker state must load, not classify corrupt")
        }
    }

    /// PR-#114 review should-fix 3: a marker left by a dead daemon is
    /// cleared at the next tick with an `interrupted` log line, so status
    /// never shows "running since …" forever.
    func testStaleRunningMarkerIsClearedAndLoggedAtNextTick() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        var state = DaemonState()
        state.running["j"] = Date(timeIntervalSince1970: 1_000_000)
        try state.save(url: stateURL)
        let logURL = dir.appendingPathComponent("daemon.log", isDirectory: false)
        let runner = DaemonRunner(config: DaemonConfig(jobs: []), harness: StubHarness(outcomes: []), stateURL: stateURL, logURL: logURL, env: runnerEnv(in: dir, extra: [:]))
        _ = try runner.runOnce(now: Date())
        let reloaded = DaemonState.load(url: stateURL)
        XCTAssertTrue(reloaded.running.isEmpty, "the stale marker is gone")
        let log = try String(contentsOf: logURL, encoding: .utf8)
        XCTAssertTrue(log.contains("outcome=interrupted"), "the dead run is logged as interrupted: \(log)")
        // q-10 (c): the interrupted marker is not a run. It clears, and it does
        // not invent history or a last run for a job that never finished.
        XCTAssertTrue(reloaded.history.isEmpty, "an interrupted marker is not a run: \(reloaded.history)")
        XCTAssertNil(reloaded.lastRuns["j"], "a run that never finished records no last run")
    }

    /// PR-#114 review should-fix 4: during a re-run, the outcome column says
    /// `running`, not the previous `done` next to `running since …`.
    func testOutcomeColumnSaysRunningWhileMarkerPresent() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        let now = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded())
        var state = DaemonState()
        state.lastRuns["j"] = now
        state.lastOutcomes["j"] = DaemonRunRecord(at: now, outcome: "done")
        state.running["j"] = now
        try state.save(url: stateURL)
        let config = DaemonConfig(jobs: [DaemonJob(name: "j", seat: "s", schedule: "daily@10:00", cwd: "", task: "t")])
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertTrue(table.contains("running since"), "the run column shows the in-flight start")
        let row = try XCTUnwrap(table.split(separator: "\n").first { $0.hasPrefix("j ") })
        XCTAssertTrue(row.hasSuffix("running"), "the outcome column says running while the marker is present: \(row)")
    }

    // MARK: - real command entry (REQ-daemon-4)

    private var realTobBinary: URL? {
        builtTobExecutable(anchor: DaemonTests.self)
    }

    private func runRealCommand(_ arguments: [String], environment: [String: String]) throws -> (status: Int32, stdout: String, stderr: String) {
        guard let binary = realTobBinary else {
            fatalError("the built tob binary is not next to the xctest bundle")
        }
        let task = Process()
        task.executableURL = binary
        task.arguments = arguments
        task.environment = environment
        let outPipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe
        try task.run()
        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        let status = task.terminationStatus
        let stdout = String(data: outData, encoding: .utf8) ?? ""
        let stderr = String(data: errData, encoding: .utf8) ?? ""
        return (status, stdout, stderr)
    }

    func testRealCommandOnceStatusAndMissingConfig() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // the real path (the real command under test) resolves the toml under
        // <real home>/.config/tob/tob.toml and the state under
        // <real home>/.local/state/tob (the real home comes from the
        // environment's HOME).
        let realHome = dir
        let tomlDir = realHome.appendingPathComponent(".config/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: tomlDir, withIntermediateDirectories: true)
        let toml = tomlDir.appendingPathComponent("tob.toml")
        let tomlContent = """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "j"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "t"
        """
        try tomlContent.write(to: toml, atomically: true, encoding: .utf8)
        let providers = tomlDir.appendingPathComponent("providers.toml")
        let providersContent = "[providers.test]\n"
        try providersContent.write(to: providers, atomically: true, encoding: .utf8)
        // pre-seeded state: one job "j" with a last run and outcome "done"
        let stateDir = realHome.appendingPathComponent(".local/state/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: stateDir, withIntermediateDirectories: true)
        let stateURL = stateDir.appendingPathComponent("daemon-state.json")
        var state = DaemonState()
        let now = Date()
        state.lastRuns["j"] = now
        state.lastOutcomes["j"] = DaemonRunRecord(at: now, outcome: "done")
        try state.save(url: stateURL)

        // environment for the real command: a clean environment (the real
        // path under test must not see other toml search paths from the
        // test process environment).
        var env: [String: String] = ["HOME": realHome.path]

        // case 1: the real command with --once must exit 0
        let (status1, _, stderr1) = try runRealCommand(["daemon", "--once"], environment: env)
        XCTAssertEqual(status1, 0, "the real command with --once must exit 0; stderr: \(stderr1)")
        // case 2: the real command with status must exit 0 and print the status table
        let (status2, stdout2, stderr2) = try runRealCommand(["daemon", "status"], environment: env)
        XCTAssertEqual(status2, 0, "the real command with status must exit 0; stderr: \(stderr2)")
        let config = DaemonConfig(jobs: [DaemonJob(name: "j", seat: "librarian", schedule: "daily@10:00", cwd: "", task: "t")])
        let expected = try DaemonCore.statusTable(config: config, stateURL: stateURL)
        let trimmed = stdout2.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertEqual(trimmed, expected, "the status output must be the status table; got: \(stdout2)")
        // case 3: a missing config must exit 1 with one plain message
        var envNo = env
        envNo["HOME"] = (dir.appendingPathComponent("nohome", isDirectory: true).path)
        let (status3, _, stderr3) = try runRealCommand(["daemon", "status"], environment: envNo)
        XCTAssertEqual(status3, 1, "a missing config must exit 1; status: \(status3), stderr: \(stderr3)")
        let nonEmpty = stderr3.trimmingCharacters(in: .whitespacesAndNewlines)
        let count = nonEmpty.components(separatedBy: "\n").count
        XCTAssertEqual(count, 1, "a missing config must print exactly one plain message; got \(count) lines: \(nonEmpty)")
    }

    // MARK: - q-10: bounded run history

    /// Two days of runs, one record each, oldest first, each naming its job and
    /// keeping its own outcome, with the schedule slot rather than the wall clock.
    func testRunHistoryAppendsOneRecordPerRunOldestFirst() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "notion-delta"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "file the deltas"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        let stateURL = dir.appendingPathComponent("daemon-state.json")
        let logURL = dir.appendingPathComponent("daemon.log")
        let lockURL = dir.appendingPathComponent("daemon.lock")
        let first = today(atHour: 10, minute: 5)
        let second = Calendar.current.date(byAdding: .day, value: 2, to: first)!
        _ = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.done]),
            stateURL: stateURL, logURL: logURL, lockURL: lockURL, now: first)
        _ = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.blocked]),
            stateURL: stateURL, logURL: logURL, lockURL: lockURL, now: second)
        let state = DaemonState.load(url: stateURL)
        XCTAssertEqual(state.history.count, 2, "one record per run: \(state.history.map(\.outcome))")
        XCTAssertEqual(state.history.map(\.job), ["notion-delta", "notion-delta"], "a flat history has to name its job")
        XCTAssertEqual(state.history.map(\.outcome), ["done", "blocked"], "each run keeps its own outcome")
        XCTAssertTrue(state.history[0].at <= state.history[1].at, "oldest first")
        XCTAssertEqual(state.history[0].slot, today(atHour: 10, minute: 0), "the slot is the 10:00 slot the run was for, not the 10:05 wall clock")
        XCTAssertEqual(
            state.history[1].slot,
            Calendar.current.date(byAdding: .day, value: 2, to: today(atHour: 10, minute: 0))
        )
        XCTAssertNil(state.lastOutcomes["notion-delta"]?.job, "the REAL run path keeps lastOutcomes job-less: the dictionary key names the job, the history carries it (corvid-agent, PR #120)")
    }

    /// The cap: a long-lived daemon cannot grow the state file without bound, and
    /// the newest records are the ones that survive.
    func testRunHistoryIsCappedAtFiftyKeepingTheNewest() throws {
        var state = DaemonState()
        for index in 0..<(DaemonState.historyCap + 10) {
            state.record(DaemonRunRecord(at: Date(timeIntervalSince1970: TimeInterval(index)), outcome: "done", job: "j"))
        }
        XCTAssertEqual(DaemonState.historyCap, 50, "the cap is 50")
        XCTAssertEqual(state.history.count, DaemonState.historyCap)
        XCTAssertEqual(state.history.first?.at, Date(timeIntervalSince1970: 10), "the ten oldest were dropped")
        XCTAssertEqual(state.history.last?.at, Date(timeIntervalSince1970: TimeInterval(DaemonState.historyCap + 9)))
    }

    /// A state file written before the history existed has no `history` key and
    /// must still load: a strict decode would classify the whole state corrupt
    /// and re-fire every daily job (the same rule as the in-flight markers).
    func testStateFromBeforeRunHistoryStillLoads() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        try """
        {"lastOutcomes":{"j":{"at":"2026-12-09T10:00:00Z","outcome":"done"}},"lastRuns":{"j":"2026-12-09T10:00:00Z"},"running":{}}
        """.write(to: stateURL, atomically: true, encoding: .utf8)
        switch DaemonState.loadClassified(url: stateURL) {
        case .loaded(let state):
            XCTAssertTrue(state.history.isEmpty, "no history key decodes as an empty list")
            XCTAssertEqual(state.lastOutcomes["j"]?.outcome, "done")
            XCTAssertNil(state.lastOutcomes["j"]?.job, "lastOutcomes records carry no job field; the key names it")
        default:
            XCTFail("pre-history state must load, not classify corrupt")
        }
    }

    /// The new field survives a write/read round trip, job and all.
    func testRunHistoryRoundTripsThroughTheStateFile() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        var state = DaemonState()
        let at = Date(timeIntervalSince1970: 1_800_000_000)
        state.record(DaemonRunRecord(at: at, outcome: "error", slot: at, job: "morning-facts"))
        try state.save(url: stateURL)
        let reloaded = DaemonState.load(url: stateURL)
        XCTAssertEqual(reloaded.history.count, 1)
        XCTAssertEqual(reloaded.history.first?.job, "morning-facts")
        XCTAssertEqual(reloaded.history.first?.outcome, "error")
        XCTAssertEqual(reloaded.history.first?.slot, at)
    }

    /// q-10 (b): the status table renders the recent runs — time, job, outcome —
    /// so a blank morning is visible without opening the JSON. An empty history
    /// adds no section, so a state file from before the history keeps its table.
    func testStatusTableRendersRecentRunsWithRealTimes() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "notion-delta"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "file the deltas"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        let stateURL = dir.appendingPathComponent("daemon-state.json")

        // No history: the table is exactly what it always was.
        try DaemonState().save(url: stateURL)
        let bare = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertFalse(bare.contains("recent runs"), "an empty history adds no section: \(bare)")

        var state = DaemonState()
        let older = Date(timeIntervalSince1970: 1_800_000_000)
        let newer = older.addingTimeInterval(3600)
        state.record(DaemonRunRecord(at: older, outcome: "done", slot: older, job: "notion-delta"))
        state.record(DaemonRunRecord(at: newer, outcome: "error", slot: newer, job: "notion-delta"))
        try state.save(url: stateURL)
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertTrue(table.contains("recent runs"), table)
        XCTAssertTrue(table.contains("notion-delta"), table)
        XCTAssertTrue(table.contains("done"), table)
        XCTAssertTrue(table.contains("error"), table)
        XCTAssertTrue(table.contains(ISO8601DateFormatter().string(from: newer)), "real times, not a tick stamp: \(table)")
        let lines = table.components(separatedBy: "\n")
        let doneIndex = firstIndex(of: "done", in: lines)
        let errorIndex = firstIndex(of: "error", in: lines)
        XCTAssertNotNil(doneIndex)
        XCTAssertNotNil(errorIndex)
        XCTAssertTrue(doneIndex! < errorIndex!, "a timeline reads oldest first: \(table)")
    }

    /// The "five newest" SHALL has a cut: seven saved records render five, the
    /// two oldest are dropped, and the header says "last 5 of 7" (corvid-agent,
    /// PR #120: the 2-record pin never exercised the suffix).
    func testStatusTableRendersOnlyTheFiveNewestOfMany() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "j"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = ""
        task = "x"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        let stateURL = dir.appendingPathComponent("daemon-state.json")
        var many = DaemonState()
        let older = Date(timeIntervalSince1970: 1_800_000_000)
        for i in 0..<7 {
            many.record(DaemonRunRecord(at: older.addingTimeInterval(Double(i) * 60), outcome: "done", job: "job-\(i)"))
        }
        try many.save(url: stateURL)
        let capped = DaemonCore.statusTable(config: config, stateURL: stateURL)
        XCTAssertTrue(capped.contains("last 5 of 7"), capped)
        XCTAssertFalse(capped.contains("job-0") || capped.contains("job-1"), "only the five newest render: \(capped)")
        XCTAssertTrue(capped.contains("job-2") && capped.contains("job-6"), capped)
    }

    private func firstIndex(of needle: String, in lines: [String]) -> Int? {
        for (index, line) in lines.enumerated() where line.contains(needle) { return index }
        return nil
    }

    // MARK: - q-20: morning lessons (REQ-core-morning-lessons-1, TOB-20)

    /// A fixture repo root with the given repo-relative files, so the collector
    /// is driven over real .md files on disk — the records the morning sweep
    /// reads — not injected strings.
    private func fixtureRepo(_ files: [(path: String, content: String)]) throws -> URL {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        for (path, content) in files {
            let url = root.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try content.write(to: url, atomically: true, encoding: .utf8)
        }
        return root
    }

    /// A fixed "now" for the trailing-week window: 2026-12-13 08:00 local, the
    /// shape the morning sweep runs at.
    private func lessonsNow() -> (date: Date, calendar: Calendar) {
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "en_US_POSIX")
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 8, minute: 0, second: 0))!
        return (date, calendar)
    }

    private let openProcessBug = """
    ---
    kind: bug
    id: 2026-12-12-process-lesson-one
    title: Bare captures stranded intent criteria
    status: open
    classification: process
    scope: in-scope
    impact: agents starting a session
    criteria: [TOB-16]
    environment: local
    revision: 9e24e7f3feb33650579f6e5b15d92e1b4d0dae74
    created: 2026-12-12T00:00:00Z
    updated: 2026-12-12T00:00:00Z
    ---
    # Bare captures stranded intent criteria

    **What happened:** Intent captures ran outside a chough session and stranded criteria on a diverged branch

    Actual: criteria stranded on a branch no agent could resume

    **Steps:** Trigger: bare hi capture before any session existed

    **Expected:** Intent capture runs inside a chough session before hi runs

    **Why it matters:** the work is lost or redone

    **Fix:** Not fixed yet.

    ## Log

    - 2026-12-12T00:00:00Z · story narration that must never reach the block · by agent
    """

    private let learnedPost = """
    ---
    id: 2026-12-11-session-first-intent
    title: "Session-first intent is a house rule"
    type: journal
    tags: [chough/journal, chough/learned]
    date: 2026-12-11
    time: 2026-12-11T12:00:00Z
    kind: learned
    ---
    # Session-first intent is a house rule

    Story body that must never reach the block.
    """

    /// AC1: the block assembles from the repo's own records — one rule line per
    /// open process-classification bug (symptom -> expected) and one per
    /// learned-kind post from the trailing week; each line cites the rule, not
    /// the story (AC2).
    func testMorningLessonsBlockAssemblesOneRuleLinePerQualifyingRecord() throws {
        let (now, calendar) = lessonsNow()
        let boundary = """
        ---
        kind: bug
        id: 2026-12-10-process-lesson-two
        status: open
        classification: process
        ---
        **What happened:** A push was recorded as done without verifying the remote

        **Expected:** Every push is verified with git ls-remote before it is called done
        """
        let repo = try fixtureRepo([
            (".chough/bugs/2026-12-12-process-lesson-one.md", openProcessBug),
            (".chough/bugs/2026-12-10-process-lesson-two.md", boundary),
            // Not a process bug: excluded however open it is.
            (".chough/bugs/2026-12-11-product-defect.md", """
            ---
            kind: bug
            id: 2026-12-11-product-defect
            status: open
            classification: product-defect
            ---
            **What happened:** product-defect bug symptom

            **Expected:** product-defect bug expected
            """),
            // Not open: excluded however process-classified it is.
            (".chough/bugs/2026-12-09-verified-process.md", """
            ---
            kind: bug
            id: 2026-12-09-verified-process
            status: verified
            classification: process
            ---
            **What happened:** verified process bug symptom

            **Expected:** verified process bug expected
            """),
            ("knowledge/journal/2026-12-11-session-first-intent.md", learnedPost),
            // Boundary of the trailing week: exactly 7 days back is still in.
            ("knowledge/journal/2026-12-06-boundary.md", """
            ---
            id: 2026-12-06-boundary
            title: Boundary post in the trailing week
            date: 2026-12-06
            kind: learned
            ---
            # Boundary post

            boundary story body
            """),
            // One day past the window: out.
            ("knowledge/journal/2026-12-05-old.md", """
            ---
            id: 2026-12-05-old
            title: old learned post
            date: 2026-12-05
            kind: learned
            ---
            # Old post
            """),
            // Not learned: excluded however recent.
            ("knowledge/journal/2026-12-11-shipped.md", """
            ---
            id: 2026-12-11-shipped
            title: shipped post
            date: 2026-12-11
            kind: shipped
            ---
            # Shipped
            """),
        ])
        let block = try XCTUnwrap(MorningLessons.block(repoRoot: repo, now: now, calendar: calendar))
        let lines = block.components(separatedBy: "\n")
        XCTAssertEqual(lines.first, "process lessons in force:", block)
        // One rule line per open process bug: symptom -> expected, the detection
        // rule and nothing else.
        XCTAssertTrue(block.contains("- Intent captures ran outside a chough session and stranded criteria on a diverged branch -> Intent capture runs inside a chough session before hi runs"), block)
        XCTAssertTrue(block.contains("- A push was recorded as done without verifying the remote -> Every push is verified with git ls-remote before it is called done"), block)
        // One line per learned post from the trailing week, title + date.
        XCTAssertTrue(block.contains("- Session-first intent is a house rule (2026-12-11)"), block)
        XCTAssertTrue(block.contains("- Boundary post in the trailing week (2026-12-06)"), block)
        // Excluded records: non-process, non-open, non-learned, past the window.
        XCTAssertFalse(block.contains("product-defect"), block)
        XCTAssertFalse(block.contains("verified process bug"), block)
        XCTAssertFalse(block.contains("old learned post"), block)
        XCTAssertFalse(block.contains("shipped post"), block)
        // The rule, not the story: no narration from the log, the Actual/Steps
        // sections, or the journal bodies.
        XCTAssertFalse(block.contains("story narration"), block)
        XCTAssertFalse(block.contains("Actual:"), block)
        XCTAssertFalse(block.contains("Trigger:"), block)
        XCTAssertFalse(block.contains("Why it matters"), block)
        XCTAssertFalse(block.contains("Story body"), block)
        XCTAssertFalse(block.contains("boundary story body"), block)
        // Exactly the qualifying records: two bugs + two in-window posts.
        XCTAssertEqual(lines.count, 5, "header + one line per qualifying record: \(block)")
        for line in lines.dropFirst() {
            XCTAssertTrue(line.hasPrefix("- "), "every lesson is a '- ' line: \(line)")
        }
    }

    /// AC2 + the leak guard: a lesson line carrying a local path or a host name
    /// is omitted, never emitted (the 2026-11-22 leak-guard lesson).
    func testMorningLessonsOmitsLinesCarryingLocalPathsOrHostNames() throws {
        let (now, calendar) = lessonsNow()
        let repo = try fixtureRepo([
            (".chough/bugs/2026-12-12-path-leak.md", """
            ---
            kind: bug
            id: 2026-12-12-path-leak
            status: open
            classification: process
            ---
            **What happened:** The sweep read /Users/tester/Development/_tob/daemon.log and printed local material

            **Expected:** The sweep reads the repo's own records only
            """),
            (".chough/bugs/2026-12-12-tilde-leak.md", """
            ---
            kind: bug
            id: 2026-12-12-tilde-leak
            status: open
            classification: process
            ---
            **What happened:** A job ran from ~/Development/_tob with the wrong config

            **Expected:** Jobs run from the configured cwd only
            """),
            ("knowledge/journal/2026-12-11-host-leak.md", """
            ---
            id: 2026-12-11-host-leak
            title: Fix the double fire on build-box.local
            date: 2026-12-11
            kind: learned
            ---
            # Fix the double fire on build-box.local
            """),
            (".chough/bugs/2026-12-12-clean.md", """
            ---
            kind: bug
            id: 2026-12-12-clean
            status: open
            classification: process
            ---
            **What happened:** A gate was recorded without the decision text

            **Expected:** Every recorded decision carries its citation
            """),
        ])
        let block = try XCTUnwrap(MorningLessons.block(repoRoot: repo, now: now, calendar: calendar))
        XCTAssertFalse(block.contains("/Users/tester"), block)
        XCTAssertFalse(block.contains("~/Development"), block)
        XCTAssertFalse(block.contains("build-box.local"), block)
        // The clean lesson still renders: the guard omits the leaking line, not
        // the whole block.
        XCTAssertTrue(block.contains("- A gate was recorded without the decision text -> Every recorded decision carries its citation"), block)
        XCTAssertEqual(block.components(separatedBy: "\n").count, 2, "only the clean lesson remains: \(block)")

        // The guard itself, as a pure predicate over an injected host name.
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("read /Users/tester/Development/_tob/log", hostName: "build-box"))
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("run from ~/Development/_tob", hostName: "build-box"))
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("on build-box the daemon double-fired", hostName: "build-box"))
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("on build-box.local the daemon double-fired", hostName: "build-box"))
        XCTAssertFalse(MorningLessons.leaksLocalMaterial("capture intent inside a chough session before hi runs", hostName: "build-box"))
        XCTAssertFalse(MorningLessons.leaksLocalMaterial("run tools/lint_limits.py then swift test", hostName: "build-box"), "repo-relative paths are the rule's own references, not leaks")
        // Review M3 (2026-12-13): the cheap exotic gaps — a home path written
        // without the slash, a percent-encoded path, and a trailing dot that
        // must not mask a host name.
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("read ~leif/Development/_tob/log", hostName: "build-box"), "~username is a home path written without the slash")
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("read /Users%2ftester/Development/_tob/log", hostName: "build-box"), "a percent-encoded path decodes to a local path")
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("on build-box. the daemon double-fired", hostName: "build-box"), "a trailing dot does not mask the host name")
        XCTAssertFalse(MorningLessons.leaksLocalMaterial("coverage is 100% clean on the box", hostName: "build-box"), "a stray percent sign is not an encoded path")
        // Review round 2 (glm53 second family): a digit after the tilde is not
        // a username — "~822 tests" is prose, not a home path (M1); and a
        // double-encoded path decodes through to the prefix check (L1).
        XCTAssertFalse(MorningLessons.leaksLocalMaterial("ran ~822 tests", hostName: "build-box"), "a digit after the tilde is prose, not a home path")
        XCTAssertTrue(MorningLessons.leaksLocalMaterial("read /Users%252ftester/Development/_tob/log", hostName: "build-box"), "a double-encoded path decodes through to the prefix check")
        XCTAssertEqual(MorningLessons.percentDecoded("a/%252Fb"), "a//b", "decoding reaches a fixpoint, bounded at three passes")
    }

    /// AC3: absent inputs mean the block is absent entirely — never an empty
    /// header. Missing directories, empty directories, and directories with
    /// only non-qualifying records all return nil.
    func testMorningLessonsBlockIsAbsentWhenInputsAreAbsent() throws {
        let (now, calendar) = lessonsNow()
        // No .chough/bugs and no knowledge/journal at all.
        let bare = try fixtureRepo([("README.md", "# repo\n")])
        XCTAssertNil(MorningLessons.block(repoRoot: bare, now: now, calendar: calendar))
        // The directories exist but hold nothing qualifying.
        let empty = try fixtureRepo([
            (".chough/bugs/2026-12-11-product-defect.md", """
            ---
            kind: bug
            id: 2026-12-11-product-defect
            status: open
            classification: product-defect
            ---
            **What happened:** x

            **Expected:** y
            """),
            ("knowledge/journal/2026-12-11-shipped.md", """
            ---
            id: 2026-12-11-shipped
            title: shipped
            date: 2026-12-11
            kind: shipped
            ---
            # shipped
            """),
        ])
        XCTAssertNil(MorningLessons.block(repoRoot: empty, now: now, calendar: calendar), "absent inputs mean an absent block, never an empty header")
        // And when a block does exist, it always carries at least one lesson.
        let withLessons = try fixtureRepo([(".chough/bugs/2026-12-12-process.md", openProcessBug)])
        let block = try XCTUnwrap(MorningLessons.block(repoRoot: withLessons, now: now, calendar: calendar))
        XCTAssertGreaterThanOrEqual(block.components(separatedBy: "\n").count, 2, block)
    }

    /// AC4: lenient parsing — malformed front matter and malformed bodies are
    /// skipped, never a crash, and never half-rendered.
    func testMorningLessonsSkipsMalformedEntriesWithoutCrashing() throws {
        let (now, calendar) = lessonsNow()
        let repo = try fixtureRepo([
            // No front matter at all.
            (".chough/bugs/no-front-matter.md", "# just a body\n\n**What happened:** x\n"),
            // An unclosed fence: malformed, skipped.
            (".chough/bugs/unclosed-fence.md", "---\nstatus: open\nclassification: process\n**What happened:** y\n"),
            // Missing status and classification.
            (".chough/bugs/no-status.md", "---\nkind: bug\n---\n**What happened:** z\n\n**Expected:** w\n"),
            // Valid front matter, but no Expected section: the rule cannot be
            // cited, so the bug is skipped.
            (".chough/bugs/no-expected.md", """
            ---
            kind: bug
            id: no-expected
            status: open
            classification: process
            ---
            **What happened:** a symptom with no expected
            """),
            // An empty file.
            (".chough/bugs/empty.md", ""),
            // A journal post with an unparseable date.
            ("knowledge/journal/bad-date.md", "---\nid: bad-date\ntitle: bad date post\ndate: not-a-date\nkind: learned\n---\n# bad\n"),
            // A journal post with no title.
            ("knowledge/journal/no-title.md", "---\nid: no-title\ndate: 2026-12-11\nkind: learned\n---\n# no title\n"),
            // The one well-formed record of each kind still renders.
            (".chough/bugs/2026-12-12-process.md", openProcessBug),
            ("knowledge/journal/2026-12-11-session-first-intent.md", learnedPost),
        ])
        let block = try XCTUnwrap(MorningLessons.block(repoRoot: repo, now: now, calendar: calendar))
        XCTAssertEqual(block.components(separatedBy: "\n").count, 3, "header + the two well-formed lessons: \(block)")
        XCTAssertTrue(block.contains("- Intent captures ran outside a chough session"), block)
        XCTAssertTrue(block.contains("- Session-first intent is a house rule (2026-12-11)"), block)
    }

    /// AC5: the rest of the morning-facts surface is unchanged — the block never
    /// leaks into the daemon's recorded output (state, log, status table), and
    /// when the block is absent those surfaces keep their exact shape. Driven
    /// through the real runner with the stub harness at the only seam that needs
    /// one (REQ-daemon-7).
    func testMorningLessonsBlockNeverLeaksIntoTheDashboardsRecordedOutput() throws {
        let repo = try fixtureRepo([
            (".chough/bugs/2026-12-12-process.md", openProcessBug),
            ("knowledge/journal/2026-12-11-session-first-intent.md", learnedPost),
        ])
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let seatsFile = dir.appendingPathComponent("tob.toml")
        try """
        [seats.librarian]
        harness = "herdr"
        template = "vault-librarian"
        runtime = "pi"
        model = "omlx/m"
        provider = "test"

        [daemon]
        tick_seconds = 30

        [[daemon.jobs]]
        name = "morning-facts"
        seat = "librarian"
        schedule = "daily@10:00"
        cwd = "\(repo.path)"
        task = "daily facts roll-up"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        try "[providers.test]\n".write(
            to: dir.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
        let env: [String: String] = ["TOB_CONFIG_HOME": dir.path]
        let config = try DaemonConfig.load(env: env)
        let stateURL = dir.appendingPathComponent("daemon-state.json")
        let logURL = dir.appendingPathComponent("daemon.log")
        let lockURL = dir.appendingPathComponent("daemon.lock")
        _ = try DaemonCore.runDue(
            config: config, env: env, harness: StubHarness(outcomes: [.done]),
            stateURL: stateURL, logURL: logURL, lockURL: lockURL,
            now: today(atHour: 10, minute: 5))
        // The block is real for this repo…
        let (now, calendar) = lessonsNow()
        XCTAssertNotNil(MorningLessons.block(repoRoot: repo, now: now, calendar: calendar))
        // …yet none of it reaches the daemon's recorded output: the state file,
        // the log line, and the status table carry no lesson text and no header.
        let stateText = try String(contentsOf: stateURL, encoding: .utf8)
        let logText = try String(contentsOf: logURL, encoding: .utf8)
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        for surface in [stateText, logText, table] {
            XCTAssertFalse(surface.contains("process lessons"), surface)
            XCTAssertFalse(surface.contains("Intent captures ran outside"), surface)
            XCTAssertFalse(surface.contains("Session-first intent"), surface)
        }
        XCTAssertTrue(table.contains("morning-facts"), table)
        XCTAssertTrue(table.contains("done"), table)
    }

    /// B1 (implementation review, 2026-12-13): the collector has a real
    /// surface — `tob morning-lessons` prints the block for the tob workspace
    /// (`TOB_WORKSPACE` override), plain text, exit 0 — the surface the
    /// morning-facts seat's task calls. Absent or empty inputs print nothing
    /// at all (never an empty header) and still exit 0: the honest-empty
    /// contract the rest of the CLI keeps.
    func testMorningLessonsCommandPrintsTheBlockForTheTobWorkspace() throws {
        // The journal line's date is computed from the real now, so the pin
        // stays inside the trailing-week window whenever the suite runs; the
        // command's collector reads the real clock (Date()), not a fixed one.
        let dayFormatter = DateFormatter()
        dayFormatter.calendar = Calendar.current
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.dateFormat = "yyyy-MM-dd"
        let yesterday = dayFormatter.string(from: Date().addingTimeInterval(-86_400))
        let repo = try fixtureRepo([
            (".chough/bugs/2026-12-12-process-lesson.md", openProcessBug),
            ("knowledge/journal/2026-12-12-yesterday.md", """
            ---
            id: 2026-12-12-yesterday
            title: "Session-first intent is a house rule"
            date: \(yesterday)
            kind: learned
            ---
            # Session-first intent is a house rule

            Story body that must never reach the block.
            """),
        ])
        let env: [String: String] = ["HOME": repo.path, "TOB_WORKSPACE": repo.path]
        let (status, stdout, stderr) = try runRealCommand(["morning-lessons"], environment: env)
        XCTAssertEqual(status, 0, "the command exits 0 with lessons; stderr: \(stderr)")
        XCTAssertTrue(stdout.contains("process lessons in force:"), stdout)
        XCTAssertTrue(stdout.contains("- Intent captures ran outside a chough session and stranded criteria on a diverged branch -> Intent capture runs inside a chough session before hi runs"), stdout)
        XCTAssertTrue(stdout.contains("- Session-first intent is a house rule (\(yesterday))"), stdout)

        // Absent inputs: an empty workspace prints nothing at all — never an
        // empty header — and still exits 0.
        let empty = try fixtureRepo([])
        let emptyEnv: [String: String] = ["HOME": empty.path, "TOB_WORKSPACE": empty.path]
        let (emptyStatus, emptyStdout, emptyStderr) = try runRealCommand(["morning-lessons"], environment: emptyEnv)
        XCTAssertEqual(emptyStatus, 0, "the command exits 0 with absent inputs; stderr: \(emptyStderr)")
        XCTAssertEqual(emptyStdout, "", "absent inputs print nothing — never an empty header")
    }

    /// q-21-4 (dogfood 2026-12-14, REQ-daemon-4): a job name longer than its
    /// column must not run into SEAT, and a `running since …` cell (longer
    /// than the LAST RUN column) must not glue onto its `running` outcome —
    /// every column stays separated. Short-value tables render as before
    /// (the existing status-table tests pin that).
    func testStatusTableKeepsColumnsSeparateWhenValuesOverflowTheirWidth() throws {
        let dir = tempRoot
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stateURL = dir.appendingPathComponent("state.json")
        let now = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded())
        var state = DaemonState()
        state.running["a-very-long-job-name-that-overflows-the-column"] = now
        try state.save(url: stateURL)
        let config = DaemonConfig(jobs: [DaemonJob(name: "a-very-long-job-name-that-overflows-the-column", seat: "qwen4-worker", schedule: "daily@10:00", cwd: "", task: "t")])
        let table = DaemonCore.statusTable(config: config, stateURL: stateURL)
        let row = table.split(separator: "\n", omittingEmptySubsequences: true).first { $0.contains("a-very-long-job-name") }
        XCTAssertNotNil(row, "the overflowing job still gets a row")
        let line = row.map(String.init) ?? ""
        XCTAssertTrue(
            line.contains("a-very-long-job-name-that-overflows-the-column qwen4-worker"),
            "a long job name must not run into the seat, got: \(line)"
        )
        XCTAssertTrue(
            line.hasSuffix(" running"),
            "the running outcome must stay separated from the 'running since …' cell, got: \(line)"
        )
    }
}
