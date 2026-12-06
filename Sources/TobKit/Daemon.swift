import Darwin
import Foundation

/**
 * tob daemon (TOB-11, Leif 2026-12-05: "tob should be the daemon and then it
 * drive all of it"): the resident process that owns scheduled jobs and drives
 * seats through the harness trait. Jobs are config, not scripts — the daemon
 * knows nothing about any domain (REQ-daemon-1).
 *
 * Config lives in the one seats file (`~/.config/tob/tob.toml`, `TOB_SEATS`
 * override, `TOB_CONFIG_HOME` for the home) as a `[daemon]` table plus
 * `[[daemon.jobs]]` array tables (REQ-daemon-2):
 *
 *     [daemon]
 *     tick_seconds = 30
 *
 *     [[daemon.jobs]]
 *     name = "notion-delta"
 *     seat = "vault-librarian"
 *     schedule = "daily@10:00"
 *     cwd = "~/Development/notes-intake"
 *     task = "file the deltas; never trash"
 *
 * The daemon holds a single-instance lock (`daemon.lock`, PID-checked, 24h
 * stale reclaim — REQ-daemon-3), records one entry per job run in
 * `daemon-state.json` (REQ-daemon-5: a daily job whose time passed while the
 * daemon was down runs exactly once on the next start), and appends one log
 * line per run carrying only timestamp, job name, seat, schedule, and
 * outcome — never task text, cwd, or any credential material (REQ-daemon-6).
 */

// MARK: - errors

public enum DaemonError: Error, Equatable, CustomStringConvertible {
    case missingConfig(String)
    case invalidJob(String, String)
    case lockHeld(String, Int?)
    case lockUnusable(String)
    case invalidSection(String)

    public var description: String {
        switch self {
        case .missingConfig(let path):
            return "daemon config not found: \(path) (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)"
        case .invalidJob(let name, let reason):
            return "daemon job \(name) is invalid: \(reason)"
        case .lockHeld(let path, let pid):
            if let pid {
                return "another tob daemon holds the lock: \(path) (pid \(pid) is alive; stop it first, or wait for it to exit)"
            }
            return "another tob daemon holds the lock: \(path) (the holder's pid is unreadable; wait for it to exit, or inspect the file)"
        case .lockUnusable(let path):
            return "cannot create or inspect the daemon lock: \(path) (check the state directory exists and is writable)"
        case .invalidSection(let reason):
            return "daemon config is invalid: \(reason)"
        }
        }
}

// MARK: - job

/// One scheduled job: a seat driven with a task text at a daily time.
public struct DaemonJob: Sendable, Equatable {
    public let name: String
    public let seat: String
    /// `daily@HH:MM` in local time (the only schedule form v1 supports).
    public let schedule: String
    public let cwd: String
    public let task: String

    public init(name: String, seat: String, schedule: String, cwd: String, task: String) {
        self.name = name
        self.seat = seat
        self.schedule = schedule
        self.cwd = cwd
        self.task = task
    }

    /// The parsed `daily@HH:MM` time, or nil when the schedule is malformed.
    public var scheduleTime: (hour: Int, minute: Int)? {
        guard schedule.hasPrefix("daily@"),
              let rest = schedule.dropFirst(6).firstIndex(of: ":") else { return nil }
        let hourPart = schedule[schedule.index(schedule.startIndex, offsetBy: 6)..<rest]
        let minutePart = schedule[schedule.index(after: rest)...]
        guard let hour = Int(hourPart), let minute = Int(minutePart),
              (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return (hour, minute)
    }

    /// REQ-daemon-2: a plain, actionable problem message, or nil when valid.
    public func validate() -> String? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            return "a job needs a non-empty name"
        }
        if seat.trimmingCharacters(in: .whitespaces).isEmpty {
            return "seat is required (the [seats.<name>] entry that runs it)"
        }
        if task.trimmingCharacters(in: .whitespaces).isEmpty {
            return "task is required (the text the seat is driven with)"
        }
        if scheduleTime == nil {
            return "schedule must be daily@HH:MM in 24-hour local time (got '\(schedule)')"
        }
        return nil
    }
}

// MARK: - config

/// The `[daemon]` section plus its `[[daemon.jobs]]` entries.
public struct DaemonConfig: Sendable, Equatable {
    public var jobs: [DaemonJob]
    /// Override for the state directory holding lock/state/log (default
    /// `~/.local/state/tob`).
    public var stateDirectory: String?
    public var tickSeconds: Int

    public static let defaultTickSeconds = 30
    public static let minimumTickSeconds = 5

    public init(jobs: [DaemonJob], stateDirectory: String? = nil, tickSeconds: Int = DaemonConfig.defaultTickSeconds) {
        self.jobs = jobs
        self.stateDirectory = stateDirectory
        self.tickSeconds = tickSeconds
    }

    /// The seats-file path the daemon config is read from (same file as the
    /// seat roster: `~/.config/tob/tob.toml`, overrides as documented there).
    public static func configFileURL(env: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        SeatsConfig.seatsFileURL(env: env["TOB_SEATS"], home: SeatsConfig.configHome(in: env))
    }

    /// Load and validate the daemon section. A missing file is a plain
    /// refusal, never a silent empty roster (REQ-daemon-2, TOB-6).
    public static func load(env: [String: String] = ProcessInfo.processInfo.environment) throws -> DaemonConfig {
        let url = configFileURL(env: env)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw DaemonError.missingConfig(url.path)
        }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            throw DaemonError.missingConfig(url.path + " (unreadable: check the file is UTF-8)")
        }
        var jobs: [DaemonJob] = []
        var stateDirectory: String?
        var tickSeconds = defaultTickSeconds
        // Which section plain key=value lines belong to: nil = outside any
        // recognized table, "daemon" = the [daemon] table, otherwise the job
        // table being built.
        var section: String?
        var jobFields: [String: String] = [:]
        for rawLine in content.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[[") && line.hasSuffix("]]") {
                try closeJobTable(jobFields, into: &jobs)
                jobFields = [:]
                let inner = String(line.dropFirst(2).dropLast(2)).trimmingCharacters(in: .whitespaces)
                if inner != "daemon.jobs" && inner.hasSuffix(".jobs") {
                    throw DaemonError.invalidSection("[[\(inner)]] is not a recognized table — job tables are [[daemon.jobs]] (check the spelling)")
                }
                section = (inner == "daemon.jobs") ? "job" : "other"
                continue
            }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                try closeJobTable(jobFields, into: &jobs)
                jobFields = [:]
                let inner = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                section = (inner == "daemon") ? "daemon" : "other"
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
                value = String(value.dropFirst().dropLast())
            }
            switch section {
            case "job": jobFields[key] = value
            case "daemon":
                if key == "state_directory" { stateDirectory = value }
                if key == "tick_seconds" {
                    guard let t = Int(value) else {
                        throw DaemonError.invalidSection("tick_seconds must be an integer (got '\(value)')")
                    }
                    tickSeconds = t
                }
            default: break
            }
        }
        try closeJobTable(jobFields, into: &jobs)

        guard tickSeconds >= minimumTickSeconds else {
            throw DaemonError.invalidSection("tick_seconds must be at least \(minimumTickSeconds) (got \(tickSeconds))")
        }
        var seen = Set<String>()
        for job in jobs {
            if let problem = job.validate() {
                throw DaemonError.invalidJob(job.name.isEmpty ? "(unnamed)" : job.name, problem)
            }
            guard seen.insert(job.name).inserted else {
                throw DaemonError.invalidJob(job.name, "duplicate job name (each [[daemon.jobs]] entry needs a unique name)")
            }
        }
        return DaemonConfig(jobs: jobs, stateDirectory: stateDirectory, tickSeconds: tickSeconds)
    }

    /// Close an open `[[daemon.jobs]]` table: an empty table is harmless, a
    /// table with fields but no name is refused (never silently dropped).
    private static func closeJobTable(_ fields: [String: String], into jobs: inout [DaemonJob]) throws {
        guard !fields.isEmpty else { return }
        guard let name = fields["name"], !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw DaemonError.invalidJob("(unnamed job table)", "a [[daemon.jobs]] entry needs a name")
        }
        jobs.append(DaemonJob(
            name: name,
            seat: fields["seat"] ?? "",
            schedule: fields["schedule"] ?? "",
            cwd: fields["cwd"] ?? "",
            task: fields["task"] ?? ""
        ))
    }
}

// MARK: - scheduler

/// Pure due/missed-run decisions (REQ-daemon-5). A job is due when the most
/// recent daily slot at or before `now` has no recorded run: today's slot
/// once its time has passed, or — when the daemon was down — the most recent
/// earlier slot, caught up exactly once. A job that has never run waits for
/// today's first slot instead of inventing missed history.
public enum DaemonScheduler {
    public static func dueJobs(
        now: Date,
        calendar: Calendar = .current,
        jobs: [DaemonJob],
        lastRuns: [String: Date]
    ) -> [DaemonJob] {
        var due: [DaemonJob] = []
        for job in jobs {
            guard let (hour, minute) = job.scheduleTime else { continue }
            guard let todayFire = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else { continue }
            let last = lastRuns[job.name]
            if last == nil && now < todayFire { continue }
            let fire = now >= todayFire ? todayFire : calendar.date(byAdding: .day, value: -1, to: todayFire)!
            if let last, last >= fire { continue }
            due.append(job)
        }
        return due
    }
}

// MARK: - state

/// One recorded run of a job.
public struct DaemonRunRecord: Codable, Sendable, Equatable {
    public var at: Date
    public var outcome: String
}

/// The durable per-job run state (`daemon-state.json`). Dates travel as
/// ISO-8601 strings on both sides (synthesized Codable + explicit strategies).
public struct DaemonState: Codable, Sendable, Equatable {
    public var lastRuns: [String: Date]
    public var lastOutcomes: [String: DaemonRunRecord]

    public init(lastRuns: [String: Date] = [:], lastOutcomes: [String: DaemonRunRecord] = [:]) {
        self.lastRuns = lastRuns
        self.lastOutcomes = lastOutcomes
    }

    public enum Load: Sendable, Equatable {
        case missing
        case loaded(DaemonState)
        case corrupt
    }

    /// Classify the state file: a corrupt file is reported, never silently
    /// treated as empty (a silently-empty state would re-fire every job).
    public static func loadClassified(url: URL) -> Load {
        guard let data = try? Data(contentsOf: url) else { return .missing }
        guard let state = try? decode(data) else { return .corrupt }
        return .loaded(state)
    }

    public static func load(url: URL) -> DaemonState {
        if case .loaded(let state) = loadClassified(url: url) { return state }
        return DaemonState()
    }

    public func save(url: URL) throws {
        // Atomic: a crash mid-write must not leave a truncated state file.
        try encodeSelf().write(to: url, options: .atomic)
    }

    private static func decode(_ data: Data) throws -> DaemonState {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(DaemonState.self, from: data)
    }

    private func encodeSelf() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }
}

// MARK: - lock

/// The single-instance lock (`daemon.lock` holding the holder's PID).
/// Acquisition is atomic (O_CREAT|O_EXCL); a lock held by a live PID with a
/// fresh mtime refuses; a dead PID's lock, or one older than 24 hours (a
/// crashed holder whose PID was recycled), is reclaimed (REQ-daemon-3).
/// Resident daemons call `refresh()` every tick so a live holder never looks
/// stale, and `release()` removes the file only while it still names this
/// process — a reclaimed holder can never delete its successor's lock.
public struct DaemonLock {
    public static let staleAfterSeconds: TimeInterval = 24 * 60 * 60

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Acquire the lock or refuse plainly.
    @discardableResult
    public static func acquire(url: URL, now: Date = Date()) throws -> DaemonLock {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var reclaimed = false
        while true {
            let fd = open(url.path, O_CREAT | O_EXCL | O_WRONLY, 0o644)
            if fd >= 0 {
                close(fd)
                try String(ProcessInfo.processInfo.processIdentifier).write(to: url, atomically: true, encoding: .utf8)
                return DaemonLock(url: url)
            }
            guard errno == EEXIST else {
                throw DaemonError.lockUnusable(url.path)
            }
            guard !reclaimed else {
                // Lost a reclaim race: someone else holds the lock again.
                throw DaemonError.lockHeld(url.path, heldPid(at: url))
            }
            let pid = heldPid(at: url)
            let fresh = isFresh(url: url, now: now)
            if fresh, let pid, isAlive(pid) {
                throw DaemonError.lockHeld(url.path, pid)
            }
            if fresh, pid == nil {
                // A holder mid-write, or an unreadable fresh lock: refuse.
                throw DaemonError.lockHeld(url.path, nil)
            }
            // Dead PID, unreadable stale file, or mtime past the window.
            try? FileManager.default.removeItem(at: url)
            reclaimed = true
        }
    }

    /// Keep a live holder's lock from looking stale (REQ-daemon-3).
    public func refresh(now: Date = Date()) {
        try? FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: url.path)
    }

    /// Remove the lock only when it still names this process.
    public func release() {
        guard let pid = DaemonLock.heldPid(at: url), pid == ProcessInfo.processInfo.processIdentifier else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func heldPid(at url: URL) -> Int? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let pid = Int(trimmed), pid > 0 else { return nil }
        return pid
    }

    static func isFresh(url: URL, now: Date) -> Bool {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let modified = attributes[.modificationDate] as? Date else { return false }
        return now.timeIntervalSince(modified) < staleAfterSeconds
    }

    static func isAlive(_ pid: Int) -> Bool {
        guard let pid32 = Int32(exactly: pid) else { return false }
        return kill(pid32, 0) == 0 || errno == EPERM
    }
}

// MARK: - runner

/// The outcome of driving one job, for logging and state.
public struct DaemonJobResult: Sendable, Equatable {
    public let job: String
    public let seat: String
    public let schedule: String
    public let outcome: String
    /// Fixed reason class for the log line (REQ-daemon-6): seat-unresolved,
    /// spawn-failed, wait-failed, daemon-error, unknown — never seat output.
    public let reason: String?
    /// Bounded, single-line detail for `daemon-state.json` only; never logged.
    public let detail: String?

    public init(job: String, seat: String, schedule: String, outcome: String, reason: String? = nil, detail: String? = nil) {
        self.job = job
        self.seat = seat
        self.schedule = schedule
        self.outcome = outcome
        self.reason = reason
        self.detail = DaemonJobResult.sanitize(detail)
    }

    /// Single-line, bounded: the state file must stay parseable and the
    /// detail must never carry a seat's multi-line output.
    static func sanitize(_ text: String?) -> String? {
        guard var t = text?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        t = t.replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        if t.count > 200 { t = String(t.prefix(200)) + "…" }
        return t
    }

    /// The one log line for this run (REQ-daemon-6: timestamp, job, seat,
    /// schedule, outcome, fixed reason class — never task text, cwd, seat
    /// output, or environment).
    public func logLine(now: Date = Date()) -> String {
        let formatter = ISO8601DateFormatter()
        var line = "\(formatter.string(from: now)) job=\(job) seat=\(seat) schedule=\(schedule) outcome=\(outcome)"
        if let reason, !reason.isEmpty { line += " reason=\(reason)" }
        return line
    }
}

/// Drives due jobs through the harness trait: resolve the seat, spawn it with
/// the job's task, wait, record, log. Generic over the harness so tests drive
/// the real runner with a stub (REQ-daemon-7).
public struct DaemonRunner<H: Harness> where H.SessionID == String, H.SpawnOptions == HarnessSpawnOptions {
    public let config: DaemonConfig
    public let harness: H
    public let stateURL: URL
    public let logURL: URL?
    /// Per-job wait bound; a hung seat fails the run instead of blocking the
    /// loop forever (plan: risks).
    public let jobTimeout: TimeInterval
    public let env: [String: String]

    public init(
        config: DaemonConfig,
        harness: H,
        stateURL: URL,
        logURL: URL? = nil,
        jobTimeout: TimeInterval = 3600,
        env: [String: String] = ProcessInfo.processInfo.environment
    ) {
        self.config = config
        self.harness = harness
        self.stateURL = stateURL
        self.logURL = logURL
        self.jobTimeout = jobTimeout
        self.env = env
    }

    /// Evaluate due jobs once and run them sequentially. Returns one result
    /// per job actually run (empty when nothing is due). A job that fails
    /// (unknown seat, spawn error, timeout, blocked/error outcome) is
    /// recorded and logged; the remaining jobs still run (REQ-daemon-1).
    @discardableResult
    public func runOnce(now: Date = Date(), calendar: Calendar = .current) throws -> [DaemonJobResult] {
        var state: DaemonState
        switch DaemonState.loadClassified(url: stateURL) {
        case .loaded(let loaded): state = loaded
        case .missing: state = DaemonState()
        case .corrupt:
            // TOB-6: say so plainly, then start fresh — a silently-empty state
            // would re-fire every job whose time had passed.
            appendLog(DaemonJobResult(job: "-", seat: "-", schedule: "-", outcome: "state-corrupt", reason: "starting-fresh").logLine(now: now))
            state = DaemonState()
        }
        let due = DaemonScheduler.dueJobs(now: now, calendar: calendar, jobs: config.jobs, lastRuns: state.lastRuns)
        var results: [DaemonJobResult] = []
        for job in due {
            let result = runJob(job, now: now)
            state.lastRuns[job.name] = now
            state.lastOutcomes[job.name] = DaemonRunRecord(at: now, outcome: result.outcome)
            results.append(result)
            appendLog(result.logLine(now: now))
            // Save after every job: a crash mid-run keeps finished jobs recorded.
            try state.save(url: stateURL)
        }
        return results
    }

    private func appendLog(_ line: String) {
        guard let logURL, let data = (line + "\n").data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: logURL) {
            try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: logURL)
        }
    }

    private func runJob(_ job: DaemonJob, now: Date) -> DaemonJobResult {
        let seat: SeatsSeat
        do {
            seat = try SeatsConfig.resolve(
                name: job.seat,
                inHome: SeatsConfig.configHome(in: env),
                env: env["TOB_SEATS"]
            )
        } catch {
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "seat-unresolved", detail: plainReason(error))
        }
        let options = HarnessSpawnOptions(
            background: true,
            timeout: jobTimeout,
            labels: ["tob-daemon-job": job.name],
            template: seat.template,
            sessionTag: "tob-daemon-\(job.name)"
        )
        let cwdURL = job.cwd.isEmpty ? nil : URL(fileURLWithPath: (job.cwd as NSString).expandingTildeInPath, isDirectory: true)
        let turn: H.TurnHandle
        do {
            (_, turn) = try harness.spawn(
                name: AgentCommandHarness.spawnName(for: seat),
                task: job.task,
                cwd: cwdURL,
                options: options
            )
        } catch {
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "spawn-failed", detail: plainReason(error))
        }
        do {
            let outcome = try harness.wait(turn, timeout: jobTimeout)
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: outcomeWord(outcome), detail: outcomeDetail(outcome))
        } catch {
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "wait-failed", detail: plainReason(error))
        }
    }

    private func outcomeWord(_ outcome: Outcome) -> String {
        switch outcome {
        case .done: return "done"
        case .blocked: return "blocked"
        case .error: return "error"
        case .message: return "message"
        case .noTurn: return "no-turn"
        case .unobserved: return "unobserved"
        }
    }

    private func outcomeDetail(_ outcome: Outcome) -> String? {
        switch outcome {
        case .error(let reason), .message(let reason): return reason
        default: return nil
        }
    }

    private func plainReason(_ error: Error) -> String {
        if let daemonError = error as? DaemonError { return daemonError.description }
        if let seatsError = error as? SeatsError { return seatsError.description }
        return String(describing: error)
    }
}
// MARK: - core (the command's testable heart)

/// The pieces `tob daemon` is made of, separated so tests drive the real
/// handler paths — config parsing, validation, lock, state, log — with a stub
/// harness at the only seam that needs one (REQ-daemon-7, TOB-9).
public enum DaemonCore {
    /// Where lock/state/log live: the configured `[daemon] state_directory`,
    /// else `~/.local/state/tob` under the resolved home. Never derived from
    /// the config path's shape, so a custom `TOB_CONFIG_HOME` cannot relocate
    /// state to an unwritable place.
    public static func stateDirectoryURL(env: [String: String] = ProcessInfo.processInfo.environment, config: DaemonConfig?) -> URL {
        if let configured = config?.stateDirectory, !configured.isEmpty {
            return URL(fileURLWithPath: (configured as NSString).expandingTildeInPath, isDirectory: true)
        }
        return TobKit.resolvedHomeDirectory(in: env).appendingPathComponent(".local/state/tob", isDirectory: true)
    }

    public static func stateFileURL(env: [String: String] = ProcessInfo.processInfo.environment, config: DaemonConfig?) -> URL {
        stateDirectoryURL(env: env, config: config).appendingPathComponent("daemon-state.json", isDirectory: false)
    }

    public static func lockFileURL(env: [String: String] = ProcessInfo.processInfo.environment, config: DaemonConfig?) -> URL {
        stateDirectoryURL(env: env, config: config).appendingPathComponent("daemon.lock", isDirectory: false)
    }

    public static func logFileURL(env: [String: String] = ProcessInfo.processInfo.environment, config: DaemonConfig?) -> URL {
        stateDirectoryURL(env: env, config: config).appendingPathComponent("daemon.log", isDirectory: false)
    }

    /// The daemon-owned rune sessions seam's socket path (REQ-daemon-1):
    /// `<state-dir>/daemon-rune.sock` — the configured `[daemon]
    /// state_directory`, else `~/.local/state/tob` under the resolved home.
    public static func runeSocketURL(env: [String: String] = ProcessInfo.processInfo.environment, config: DaemonConfig?) -> URL {
        stateDirectoryURL(env: env, config: config).appendingPathComponent("daemon-rune.sock", isDirectory: false)
    }

    /// REQ-daemon-2: every job validated, and every seat it names resolvable,
    /// before anything spawns. One plain, actionable message per problem; the
    /// job name appears exactly once in each.
    public static func validationProblems(config: DaemonConfig, env: [String: String] = ProcessInfo.processInfo.environment) -> [String] {
        var problems: [String] = []
        for job in config.jobs {
            if let problem = job.validate() {
                problems.append("job \(job.name): \(problem)")
                continue
            }
            do {
                _ = try SeatsConfig.resolve(name: job.seat, inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
            } catch {
                problems.append("job \(job.name): seat '\(job.seat)' does not resolve — \(plain(error))")
            }
        }
        return problems
    }

    /// One due-check with the lock held: run due jobs, release. Backs
    /// `tob daemon --once` and the resident loop's tick body.
    public static func runDue<H: Harness>(
        config: DaemonConfig,
        env: [String: String] = ProcessInfo.processInfo.environment,
        harness: H,
        stateURL: URL,
        logURL: URL?,
        lockURL: URL,
        jobTimeout: TimeInterval = 3600,
        now: Date = Date(),
        calendar: Calendar = .current
    ) throws -> [DaemonJobResult] where H.SessionID == String, H.SpawnOptions == HarnessSpawnOptions {
        let lock = try DaemonLock.acquire(url: lockURL, now: now)
        defer { lock.release() }
        let runner = DaemonRunner(config: config, harness: harness, stateURL: stateURL, logURL: logURL, jobTimeout: jobTimeout, env: env)
        return try runner.runOnce(now: now, calendar: calendar)
    }

    /// The `status` table: one row per job with its last run and outcome.
    public static func statusTable(config: DaemonConfig, stateURL: URL) -> String {
        guard !config.jobs.isEmpty else { return "" }
        let state = DaemonState.load(url: stateURL)
        let formatter = ISO8601DateFormatter()
        func column(_ value: String, _ width: Int) -> String {
            value.count >= width ? value : value + String(repeating: " ", count: width - value.count)
        }
        var lines = [column("JOB", 20) + column("SEAT", 18) + column("SCHEDULE", 14) + column("LAST RUN", 22) + "OUTCOME"]
        for job in config.jobs.sorted(by: { $0.name < $1.name }) {
            let last = state.lastRuns[job.name].map { formatter.string(from: $0) } ?? "never"
            let outcome = state.lastOutcomes[job.name]?.outcome ?? "-"
            lines.append(column(job.name, 20) + column(job.seat, 18) + column(job.schedule, 14) + column(last, 22) + outcome)
        }
        return lines.joined(separator: "\n")
    }

    public static func plain(_ error: Error) -> String {
        if let error = error as? DaemonError { return error.description }
        if let error = error as? SeatsError { return error.description }
        return String(describing: error)
    }
}

// MARK: - daemon-owned rune sessions (REQ-daemon-1, REQ-core-52)

/**
 The tob daemon owns the live rune sessions (Leif's scope approval, 2026-12-06:
 "The tob daemon process owns the live rune session (it holds the RuneHarness
 and rune PTY children). A later tob command reads/stops a rune session by
 asking the daemon. The HarnessSessionStore file is the RECORD, not the living
 session."):

 - `DaemonRuneSessions` is the daemon-side OWNER: it holds the backend (the
   `RuneHarness` in production — wired with the `HarnessSessionStore` so the
   outcome record persists — and the rune PTY children it spawns) and serves
   the six trait operations on one Unix-domain socket in the daemon's state
   directory (`<state-dir>/daemon-rune.sock`), line-delimited JSON in both
   directions. Generic over the backend so tests drive the real seam with a
   stub (no PTY needed).
 - `DaemonRuneProxy` is the conductor-side handle: a `Harness` that forwards
   the six trait operations to the daemon, so a party round launched through
   it has its rune sessions owned by the daemon — they survive the conductor
   process that requested them, and a later tob process reads or stops them
   through the same seam.
 - `DaemonRuneClient` is the ask-the-daemon read/stop surface for later tob
   commands (`tob daemon rune read|stop <session>`): a bounded transcript
   read and a kill, by asking the daemon — never by touching the PTY.

 The HarnessSessionStore file remains the outcome record, not the living
 session. Every client call is bounded (connect, write and read deadlines):
 when the daemon is absent the failure is plain and names the daemon and the
 fix, never a hang.
 */

// MARK: errors

public enum DaemonRuneError: Error, Equatable, CustomStringConvertible {
    /// The daemon is not there: the socket is missing, stale, or the connect
    /// timed out. The message names the daemon and the fix — never a hang.
    case daemonAbsent(socketPath: String, reason: String)
    /// The daemon is there and refused, or did not answer in time.
    case requestFailed(String)
    /// The daemon answered unreadably.
    case badResponse(String)

    public var description: String {
        switch self {
        case .daemonAbsent(let path, let reason):
            return "the tob daemon is not running (\(reason): \(path)) — rune sessions are daemon-owned; start the daemon with: tob daemon run"
        case .requestFailed(let reason):
            return "daemon rune request failed: \(reason)"
        case .badResponse(let reason):
            return "the tob daemon answered unreadably: \(reason)"
        }
    }
}

// MARK: wire

/// One request line on the daemon rune socket: the op plus the fields it
/// carries (unused fields are nil on the wire).
public struct DaemonRuneRequest: Codable, Sendable {
    public var op: String
    public var name: String?
    public var task: String?
    public var cwd: String?
    public var background: Bool?
    public var timeout: Double?
    public var template: String?
    public var runtime: [String]?
    public var sessionTag: String?
    public var session: String?
    public var text: String?
    public var turnSession: String?
    public var turnNumber: Int?

    public init(op: String) {
        self.op = op
    }
}

/// One session ref on the wire (`ls`).
public struct DaemonRuneSessionWire: Codable, Sendable {
    public var address: String
    public var state: String
    public var name: String?
    public var template: String?
}

/// One response line on the daemon rune socket: `ok` plus the fields the op
/// answers with (unused fields are nil on the wire).
public struct DaemonRuneResponse: Codable, Sendable {
    public var ok: Bool
    public var error: String?
    public var session: String?
    public var turnSession: String?
    public var turnNumber: Int?
    public var outcome: Outcome?
    public var transcriptSession: String?
    public var transcriptStatus: String?
    public var transcriptText: String?
    public var transcriptComplete: Bool?
    public var transcriptHow: String?
    public var transcriptWhy: String?
    public var sessions: [DaemonRuneSessionWire]?

    public init(
        ok: Bool = false,
        error: String? = nil,
        session: String? = nil,
        turnSession: String? = nil,
        turnNumber: Int? = nil,
        outcome: Outcome? = nil,
        transcriptSession: String? = nil,
        transcriptStatus: String? = nil,
        transcriptText: String? = nil,
        transcriptComplete: Bool? = nil,
        transcriptHow: String? = nil,
        transcriptWhy: String? = nil,
        sessions: [DaemonRuneSessionWire]? = nil
    ) {
        self.ok = ok
        self.error = error
        self.session = session
        self.turnSession = turnSession
        self.turnNumber = turnNumber
        self.outcome = outcome
        self.transcriptSession = transcriptSession
        self.transcriptStatus = transcriptStatus
        self.transcriptText = transcriptText
        self.transcriptComplete = transcriptComplete
        self.transcriptHow = transcriptHow
        self.transcriptWhy = transcriptWhy
        self.sessions = sessions
    }
}

// MARK: transport (the client side of the seam)

/**
 The bounded transport behind every ask-the-daemon call: connect with a
 deadline, write the request line, read the answer line with a deadline. When
 the daemon is absent the failure is `DaemonRuneError.daemonAbsent` — a plain
 message naming the daemon and the fix, never a hang.
 */
public enum DaemonRuneTransport {
    /// Send one request and return the daemon's answer. Every phase is
    /// bounded: connect, write, read.
    public static func send(
        _ request: DaemonRuneRequest,
        to socketURL: URL,
        connectTimeout: TimeInterval = 5,
        writeTimeout: TimeInterval = 30,
        readTimeout: TimeInterval = 60
    ) throws -> DaemonRuneResponse {
        let fd = try connect(socketURL: socketURL, timeout: connectTimeout)
        defer { close(fd) }
        try writeAll(fd, encoded(request), timeout: writeTimeout)
        let line = try readLine(fd: fd, timeout: readTimeout, socketURL: socketURL)
        guard let response = try? JSONDecoder().decode(DaemonRuneResponse.self, from: line) else {
            throw DaemonRuneError.badResponse("the answer was not a daemon rune response")
        }
        guard response.ok else {
            throw DaemonRuneError.requestFailed(response.error ?? "the daemon refused the request")
        }
        return response
    }

    /// Whether a daemon is serving this socket right now (a bounded connect
    /// probe): the conductor's daemon-ownership check. Never throws, never
    /// hangs past the probe deadline.
    public static func isAvailable(socketURL: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: socketURL.path) else { return false }
        guard let fd = try? connect(socketURL: socketURL, timeout: 2) else { return false }
        close(fd)
        return true
    }

    static func encoded(_ request: DaemonRuneRequest) -> [UInt8] {
        var data = (try? JSONEncoder().encode(request)) ?? Data("{\"op\":\"invalid\"}".utf8)
        data.append(0x0A)
        return [UInt8](data)
    }

    /// Connect with a deadline: a non-blocking connect plus a bounded poll,
    /// so a stale socket or a wedged listener fails plainly instead of
    /// hanging the caller.
    static func connect(socketURL: URL, timeout: TimeInterval) throws -> Int32 {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else {
            throw DaemonRuneError.requestFailed("socket() failed: \(String(cString: strerror(errno)))")
        }
        var addr: sockaddr_un
        do {
            addr = try makeAddress(socketURL.path)
        } catch {
            close(fd)
            throw error
        }
        let blockingFlags = fcntl(fd, F_GETFL, 0)
        _ = fcntl(fd, F_SETFL, blockingFlags | O_NONBLOCK)
        let rv = withUnsafePointer(to: &addr) { addrPtr in
            addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                Darwin.connect(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        if rv < 0 {
            if errno == EINPROGRESS {
                var pfd = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                let pr = poll(&pfd, 1, Int32(max(1, (timeout * 1000).rounded())))
                if pr == 0 {
                    close(fd)
                    throw DaemonRuneError.daemonAbsent(socketPath: socketURL.path, reason: "the connect timed out after \(Int(timeout))s")
                }
                if pr < 0 {
                    let err = errno
                    close(fd)
                    throw absentOrFailed(socketURL, err)
                }
                var soError: Int32 = 0
                var optionLength = socklen_t(MemoryLayout<Int32>.size)
                _ = getsockopt(fd, SOL_SOCKET, SO_ERROR, &soError, &optionLength)
                if soError != 0 {
                    close(fd)
                    throw absentOrFailed(socketURL, soError)
                }
            } else {
                let err = errno
                close(fd)
                throw absentOrFailed(socketURL, err)
            }
        }
        _ = fcntl(fd, F_SETFL, blockingFlags)
        return fd
    }

    static func absentOrFailed(_ socketURL: URL, _ err: Int32) -> DaemonRuneError {
        switch err {
        case ENOENT:
            return .daemonAbsent(socketPath: socketURL.path, reason: "no daemon-rune socket at the path")
        case ECONNREFUSED:
            return .daemonAbsent(socketPath: socketURL.path, reason: "the socket is stale — the daemon that held it is not serving")
        default:
            return .daemonAbsent(socketPath: socketURL.path, reason: String(cString: strerror(err)))
        }
    }

    static func writeAll(_ fd: Int32, _ data: [UInt8], timeout: TimeInterval) throws {
        var sendTimeout = timeval(tv_sec: Int(max(1, timeout.rounded())), tv_usec: 0)
        _ = withUnsafePointer(to: &sendTimeout) { ptr in
            setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
        }
        var offset = 0
        while offset < data.count {
            let n = data.withUnsafeBufferPointer { buffer -> Int in
                guard let base = buffer.baseAddress else { return -1 }
                return write(fd, base.advanced(by: offset), data.count - offset)
            }
            if n > 0 {
                offset += n
            } else if n < 0 {
                if errno == EINTR { continue }
                throw DaemonRuneError.requestFailed("writing the request to the daemon failed: \(String(cString: strerror(errno)))")
            }
        }
    }

    static func readLine(fd: Int32, timeout: TimeInterval, socketURL: URL) throws -> Data {
        var receiveTimeout = timeval(tv_sec: Int(max(1, timeout.rounded())), tv_usec: 0)
        _ = withUnsafePointer(to: &receiveTimeout) { ptr in
            setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
        }
        var buffer = Data()
        var scratch = [UInt8](repeating: 0, count: 1 << 20)
        while !buffer.contains(0x0A) {
            let n = read(fd, &scratch, scratch.count)
            if n > 0 {
                buffer.append(contentsOf: scratch[0..<n])
                if buffer.count > 8 * 1024 * 1024 {
                    throw DaemonRuneError.badResponse("the daemon's answer exceeded the 8 MiB bound")
                }
            } else if n == 0 {
                break
            } else {
                if errno == EINTR { continue }
                if errno == EAGAIN || errno == EWOULDBLOCK {
                    throw DaemonRuneError.requestFailed("the daemon did not answer within the \(Int(timeout))s deadline — it may be wedged (check: tob daemon status)")
                }
                throw DaemonRuneError.requestFailed("reading the daemon's answer failed: \(String(cString: strerror(errno))) (socket: \(socketURL.path))")
            }
        }
        guard let newline = buffer.firstIndex(of: 0x0A) else {
            throw DaemonRuneError.badResponse("the daemon closed without answering")
        }
        return Data(buffer[buffer.startIndex..<newline])
    }

    /// Fill a `sockaddr_un` for one path (the sun_path buffer bounds the path).
    static func makeAddress(_ path: String) throws -> sockaddr_un {
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < 104 else {
            throw DaemonRuneError.requestFailed("the socket path is too long for a Unix socket (104 bytes): \(path)")
        }
        _ = withUnsafeMutablePointer(to: &addr.sun_path) { sunPathPtr in
            sunPathPtr.withMemoryRebound(to: CChar.self, capacity: bytes.count + 1) { destination in
                bytes.withUnsafeBufferPointer { source in
                    guard let base = source.baseAddress else {
                        destination[0] = 0
                        return
                    }
                    memcpy(destination, base, source.count)
                    destination[source.count] = 0
                }
            }
        }
        return addr
    }
}

// MARK: the daemon-side owner

/**
 The daemon-side owner of the live rune sessions: it holds the backend (the
 RuneHarness in production — the rune PTY children live in this process —
 wired with the HarnessSessionStore so the outcome record persists) and serves
 the conductor-facing operations on its Unix socket. Generic over the backend
 so tests drive the real seam with a stub where a PTY is not available.
 */
public final class DaemonRuneSessions<Backend: Harness>: @unchecked Sendable
where Backend.SessionID == String, Backend.TurnHandle == HarnessTurn, Backend.Transcript == HarnessTranscript, Backend.SpawnOptions == HarnessSpawnOptions {
    public let socketURL: URL
    public let backend: Backend

    /// The transcript bound the seam serves (the tail): the owner never serves
    /// an unbounded transcript across the socket.
    public static var transcriptBoundCharacters: Int { 65_536 }

    private var listenerFD: Int32 = -1
    private var serving = false
    private let stateQueue = DispatchQueue(label: "tob.daemon-rune-sessions.state")
    private var acceptThread: Thread?

    public init(backend: Backend, socketURL: URL) {
        self.backend = backend
        self.socketURL = socketURL
    }

    /// Bind the socket and start serving on a background thread. A stale socket
    /// file (a crashed daemon's) is unlinked so the bind succeeds.
    public func start() throws {
        try stateQueue.sync {
            guard !serving else { return }
            try FileManager.default.createDirectory(at: socketURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            unlink(socketURL.path)
            let fd = socket(AF_UNIX, SOCK_STREAM, 0)
            guard fd >= 0 else {
                throw DaemonRuneError.requestFailed("socket() failed: \(String(cString: strerror(errno)))")
            }
            let addr = try DaemonRuneTransport.makeAddress(socketURL.path)
            var mutableAddr = addr
            let rv = withUnsafePointer(to: &mutableAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                    bind(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
                }
            }
            guard rv == 0 else {
                let err = errno
                close(fd)
                throw DaemonRuneError.requestFailed("binding the daemon rune socket failed: \(String(cString: strerror(err))) (\(socketURL.path))")
            }
            guard listen(fd, 16) == 0 else {
                let err = errno
                close(fd)
                unlink(socketURL.path)
                throw DaemonRuneError.requestFailed("listening on the daemon rune socket failed: \(String(cString: strerror(err)))")
            }
            listenerFD = fd
            serving = true
        }
        let thread = Thread { [self] in self.acceptLoop() }
        thread.name = "tob.daemon-rune-sessions"
        stateQueue.sync { acceptThread = thread }
        thread.start()
    }

    /// Stop serving and remove the socket file. One self-connect wakes the
    /// blocked accept so the thread exits instead of lingering on a closed fd.
    public func stop() {
        stateQueue.sync {
            guard serving else { return }
            serving = false
            if let wakeup = try? DaemonRuneTransport.connect(socketURL: socketURL, timeout: 1) {
                close(wakeup)
            }
            close(listenerFD)
            listenerFD = -1
            unlink(socketURL.path)
        }
    }

    /// Whether the owner is serving.
    public var isServing: Bool {
        stateQueue.sync { serving }
    }

    private func acceptLoop() {
        while stateQueue.sync(execute: { serving }) {
            var clientAddr = sockaddr_un()
            var clientLen = socklen_t(MemoryLayout<sockaddr_un>.size)
            let clientFD = withUnsafeMutablePointer(to: &clientAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                    accept(listenerFD, sockaddrPtr, &clientLen)
                }
            }
            if clientFD < 0 {
                if errno == EINTR { continue }
                return
            }
            DispatchQueue.global().async { [self] in
                self.serve(connectionFD: clientFD)
            }
        }
    }

    private func serve(connectionFD: Int32) {
        defer { close(connectionFD) }
        var buffer = Data()
        var scratch = [UInt8](repeating: 0, count: 1 << 20)
        while true {
            let n = read(connectionFD, &scratch, scratch.count)
            if n > 0 {
                buffer.append(contentsOf: scratch[0..<n])
                while let newline = buffer.firstIndex(of: 0x0A) {
                    let line = Data(buffer[buffer.startIndex..<newline])
                    buffer.removeSubrange(buffer.startIndex...newline)
                    handleConnection(line: line, on: connectionFD)
                }
                if buffer.count > 8 * 1024 * 1024 { return }
            } else if n == 0 {
                return
            } else {
                if errno == EINTR { continue }
                return
            }
        }
    }

    private func handleConnection(line: Data, on fd: Int32) {
        guard let request = try? JSONDecoder().decode(DaemonRuneRequest.self, from: line) else {
            writeLine(DaemonRuneResponse(ok: false, error: "the request line was not a daemon rune request"), to: fd)
            return
        }
        writeLine(handle(request), to: fd)
    }

    private func writeLine(_ response: DaemonRuneResponse, to fd: Int32) {
        guard let data = try? JSONEncoder().encode(response) else { return }
        var bytes = [UInt8](data)
        bytes.append(0x0A)
        var offset = 0
        while offset < bytes.count {
            let n = bytes.withUnsafeBufferPointer { buffer -> Int in
                guard let base = buffer.baseAddress else { return -1 }
                return write(fd, base.advanced(by: offset), bytes.count - offset)
            }
            if n > 0 {
                offset += n
            } else if n < 0, errno == EINTR {
                continue
            } else {
                return
            }
        }
    }

    /// Handle one request: the same dispatch the socket handler runs, exposed
    /// so tests drive the seam's real logic without a PTY (and without a
    /// socket). Never throws — the refusal is the answer (`ok: false`).
    public func handle(_ request: DaemonRuneRequest) -> DaemonRuneResponse {
        do {
            switch request.op {
            case "spawn":
                guard let name = request.name, !name.isEmpty else {
                    return DaemonRuneResponse(ok: false, error: "spawn needs a session name")
                }
                let options = HarnessSpawnOptions(
                    background: request.background ?? false,
                    timeout: request.timeout,
                    template: request.template,
                    runtime: request.runtime,
                    sessionTag: request.sessionTag
                )
                let (sessionID, turn) = try backend.spawn(
                    name: name,
                    task: request.task ?? "",
                    cwd: request.cwd.map { URL(fileURLWithPath: $0, isDirectory: true) },
                    options: options
                )
                return DaemonRuneResponse(ok: true, session: sessionID, turnSession: turn.session, turnNumber: turn.turn)
            case "send":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "send needs a session")
                }
                let turn = try backend.send(session, text: request.text ?? "")
                return DaemonRuneResponse(ok: true, session: session, turnSession: turn.session, turnNumber: turn.turn)
            case "read":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "read needs a session")
                }
                let transcript = try backend.read(session)
                let text = transcript.text
                let bounded = text.count > Self.transcriptBoundCharacters
                    ? String(text.suffix(Self.transcriptBoundCharacters))
                    : text
                return DaemonRuneResponse(
                    ok: true,
                    transcriptSession: transcript.sessionID,
                    transcriptStatus: transcript.status?.rawValue,
                    transcriptText: bounded,
                    transcriptComplete: transcript.complete,
                    transcriptHow: transcript.how,
                    transcriptWhy: transcript.why
                )
            case "wait":
                guard let turnSession = request.turnSession else {
                    return DaemonRuneResponse(ok: false, error: "wait needs a turn session")
                }
                let turn = HarnessTurn(session: turnSession, turn: request.turnNumber)
                let outcome = try backend.wait(turn, timeout: request.timeout)
                return DaemonRuneResponse(ok: true, session: turnSession, outcome: outcome)
            case "ls":
                let refs = try backend.ls()
                return DaemonRuneResponse(
                    ok: true,
                    sessions: refs.map {
                        DaemonRuneSessionWire(address: $0.address, state: $0.state, name: $0.name, template: $0.template)
                    }
                )
            case "kill":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "kill needs a session")
                }
                try backend.kill(session)
                return DaemonRuneResponse(ok: true, session: session)
            default:
                return DaemonRuneResponse(ok: false, error: "unknown op '\(request.op)' (the seam serves spawn, send, read, wait, ls, kill)")
            }
        } catch {
            return DaemonRuneResponse(ok: false, error: DaemonCore.plain(error))
        }
    }
}

// MARK: the conductor-side proxy

/**
 The conductor-side handle for daemon-owned rune sessions: a `Harness` that
 forwards the six trait operations to the daemon over the seam's socket. A
 party round launched through this proxy has its rune sessions owned by the
 daemon — the PTY children live in the daemon process, so they survive the
 conductor process that requested them, and a later tob process reads or stops
 them by asking the daemon. Every call is bounded; a missing daemon fails
 plainly (never hangs).
 */
public final class DaemonRuneProxy: Harness, @unchecked Sendable {
    public typealias SessionID = String
    public typealias TurnHandle = HarnessTurn
    public typealias Transcript = HarnessTranscript
    public typealias SpawnOptions = HarnessSpawnOptions

    public let socketURL: URL

    public init(socketURL: URL) {
        self.socketURL = socketURL
    }

    public func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        var request = DaemonRuneRequest(op: "spawn")
        request.name = name
        request.task = task
        request.cwd = cwd?.path
        request.background = options?.background ?? false
        request.timeout = options?.timeout
        request.template = options?.template
        request.runtime = options?.runtime
        request.sessionTag = options?.sessionTag
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 120)
        guard let session = response.session, !session.isEmpty else {
            throw DaemonRuneError.badResponse("the daemon answered a spawn without a session")
        }
        return (session, HarnessTurn(session: response.turnSession ?? session, turn: response.turnNumber))
    }

    public func send(_ session: SessionID, text: String) throws -> TurnHandle {
        var request = DaemonRuneRequest(op: "send")
        request.session = session
        request.text = text
        // The daemon-side send settles the turn through the backend's own
        // settle rules (bounded by the backend's default settle window); the
        // read deadline covers the settle plus a margin.
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 300)
        guard let turnSession = response.turnSession else {
            throw DaemonRuneError.badResponse("the daemon answered a send without a turn")
        }
        return HarnessTurn(session: turnSession, turn: response.turnNumber)
    }

    public func read(_ session: SessionID) throws -> Transcript {
        var request = DaemonRuneRequest(op: "read")
        request.session = session
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 60)
        return HarnessTranscript(
            sessionID: response.transcriptSession ?? session,
            status: response.transcriptStatus.flatMap(HarnessStatus.init(rawValue:)),
            text: response.transcriptText ?? "",
            complete: response.transcriptComplete ?? false,
            how: response.transcriptHow ?? "transcript",
            why: response.transcriptWhy
        )
    }

    public func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        var request = DaemonRuneRequest(op: "wait")
        request.turnSession = turn.session
        request.turnNumber = turn.turn
        request.timeout = timeout
        // The daemon-side wait honours the conductor's bound; the read
        // deadline covers it plus a margin.
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: (timeout ?? 240) + 60)
        guard let outcome = response.outcome else {
            throw DaemonRuneError.badResponse("the daemon answered a wait without an outcome")
        }
        return outcome
    }

    public func ls() throws -> [SessionRef] {
        var request = DaemonRuneRequest(op: "ls")
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 30)
        return (response.sessions ?? []).map {
            SessionRef(address: $0.address, state: $0.state, name: $0.name, template: $0.template)
        }
    }

    public func kill(_ session: SessionID) throws {
        var request = DaemonRuneRequest(op: "kill")
        request.session = session
        _ = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 60)
    }
}

// MARK: the ask-the-daemon read/stop surface

/**
 The read/stop surface a later tob command uses to read or stop a
 conductor-started rune session by asking the daemon (REQ-daemon-1): the
 bounded transcript read and the kill, over the seam's socket. The
 HarnessSessionStore file remains the outcome record, not the living session —
 the living session is the daemon's.
 */
public enum DaemonRuneClient {
    /// One daemon-owned rune session's bounded transcript.
    public struct RuneRead: Sendable, Equatable {
        public let sessionID: String
        public let status: HarnessStatus?
        public let text: String
        public let complete: Bool
        public let how: String

        public init(sessionID: String, status: HarnessStatus?, text: String, complete: Bool, how: String) {
            self.sessionID = sessionID
            self.status = status
            self.text = text
            self.complete = complete
            self.how = how
        }
    }

    /// Read one daemon-owned rune session's bounded transcript by asking the
    /// daemon. When the daemon is absent this fails plainly, naming it — never
    /// a hang.
    public static func read(session: String, socketURL: URL, timeout: TimeInterval = 30) throws -> RuneRead {
        var request = DaemonRuneRequest(op: "read")
        request.session = session
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: timeout)
        return RuneRead(
            sessionID: response.transcriptSession ?? session,
            status: response.transcriptStatus.flatMap(HarnessStatus.init(rawValue:)),
            text: response.transcriptText ?? "",
            complete: response.transcriptComplete ?? false,
            how: response.transcriptHow ?? "transcript"
        )
    }

    /// Stop one daemon-owned rune session by asking the daemon (kill). When
    /// the daemon is absent this fails plainly, naming it — never a hang.
    public static func stop(session: String, socketURL: URL, timeout: TimeInterval = 30) throws {
        var request = DaemonRuneRequest(op: "kill")
        request.session = session
        _ = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: timeout)
    }
}
