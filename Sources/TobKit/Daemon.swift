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
 *     cwd = "~/Development/notion-intake"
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
    case lockHeld(String, Int)

    public var description: String {
        switch self {
        case .missingConfig(let path):
            return "daemon config not found: \(path) (create it, or point TOB_SEATS at a file with a [daemon] table and [[daemon.jobs]] entries)"
        case .invalidJob(let name, let reason):
            return "daemon job \(name) is invalid: \(reason)"
        case .lockHeld(let path, let pid):
            return "another tob daemon holds the lock: \(path) (pid \(pid) is alive; stop it first, or wait for it to exit)"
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
            return "job \(name): seat is required (the [seats.<name>] entry that runs it)"
        }
        if task.trimmingCharacters(in: .whitespaces).isEmpty {
            return "job \(name): task is required (the text the seat is driven with)"
        }
        if scheduleTime == nil {
            return "job \(name): schedule must be daily@HH:MM in 24-hour local time (got '\(schedule)')"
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
                // Close any open job table before opening a new one.
                if section == "job", let built = buildJob(jobFields) { jobs.append(built) }
                jobFields = [:]
                let inner = String(line.dropFirst(2).dropLast(2)).trimmingCharacters(in: .whitespaces)
                section = (inner == "daemon.jobs") ? "job" : "other"
                continue
            }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                if section == "job", let built = buildJob(jobFields) { jobs.append(built) }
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
                if key == "tick_seconds", let t = Int(value) { tickSeconds = t }
            default: break
            }
        }
        if section == "job", let built = buildJob(jobFields) { jobs.append(built) }

        guard tickSeconds >= minimumTickSeconds else {
            throw DaemonError.invalidJob("daemon", "tick_seconds must be at least \(minimumTickSeconds) (got \(tickSeconds))")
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

    private static func buildJob(_ fields: [String: String]) -> DaemonJob? {
        let name = fields["name"] ?? ""
        guard !name.isEmpty || fields["seat"] != nil else { return nil }
        return DaemonJob(
            name: name,
            seat: fields["seat"] ?? "",
            schedule: fields["schedule"] ?? "",
            cwd: fields["cwd"] ?? "",
            task: fields["task"] ?? ""
        )
    }
}

// MARK: - scheduler

/// Pure due/missed-run decisions (REQ-daemon-5): a job is due when its daily
/// time has passed and it has not run today; a job whose time passed on an
/// earlier day while the daemon was down is due exactly once.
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
            if let last = lastRuns[job.name], calendar.isDateInToday(last) { continue }
            guard let fire = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else { continue }
            if now >= fire { due.append(job) }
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

    public static func load(url: URL) -> DaemonState {
        guard let data = try? Data(contentsOf: url),
              let state = try? decode(data) else {
            return DaemonState()
        }
        return state
    }

    public func save(url: URL) throws {
        try encodeSelf().write(to: url)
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

/// The single-instance lock (`daemon.lock` holding the holder's PID). A lock
/// whose PID is dead, or older than 24 hours, is reclaimed (REQ-daemon-3).
public struct DaemonLock {
    public static let staleAfterSeconds: TimeInterval = 24 * 60 * 60

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Acquire the lock or refuse plainly. Returns the released handle on
    /// success; throws `DaemonError.lockHeld` when a live holder exists.
    @discardableResult
    public static func acquire(url: URL, now: Date = Date()) throws -> DaemonLock {
        let lock = DaemonLock(url: url)
        if let data = try? Data(contentsOf: url),
           let text = String(data: data, encoding: .utf8),
           let pid = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)),
           pid > 0, isAlive(pid) {
            if let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
               let modified = attributes[.modificationDate] as? Date,
               now.timeIntervalSince(modified) < staleAfterSeconds {
                throw DaemonError.lockHeld(url.path, pid)
            }
        }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try String(ProcessInfo.processInfo.processIdentifier).write(to: url, atomically: true, encoding: .utf8)
        return lock
    }

    public func release() {
        try? FileManager.default.removeItem(at: url)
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
    public let outcome: String
    public let detail: String?

    /// The one log line for this run (REQ-daemon-6: timestamp, job, seat,
    /// outcome only — never task text, cwd, or environment).
    public func logLine(now: Date = Date()) -> String {
        let formatter = ISO8601DateFormatter()
        var line = "\(formatter.string(from: now)) job=\(job) seat=\(seat) outcome=\(outcome)"
        if let detail, !detail.isEmpty { line += " detail=\(detail)" }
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
        var state = DaemonState.load(url: stateURL)
        let due = DaemonScheduler.dueJobs(now: now, calendar: calendar, jobs: config.jobs, lastRuns: state.lastRuns)
        var results: [DaemonJobResult] = []
        for job in due {
            let result = runJob(job, now: now)
            state.lastRuns[job.name] = now
            state.lastOutcomes[job.name] = DaemonRunRecord(at: now, outcome: result.outcome)
            results.append(result)
            if let logURL {
                if let data = (result.logLine(now: now) + "\n").data(using: .utf8) {
                    if let handle = try? FileHandle(forWritingTo: logURL) {
                        try? handle.seekToEnd()
                        try? handle.write(contentsOf: data)
                        try? handle.close()
                    } else {
                        try? data.write(to: logURL)
                    }
                }
            }
        }
        if !results.isEmpty {
            try state.save(url: stateURL)
        }
        return results
    }

    private func runJob(_ job: DaemonJob, now: Date) -> DaemonJobResult {
        do {
            let seat = try SeatsConfig.resolve(
                name: job.seat,
                inHome: SeatsConfig.configHome(in: env),
                env: env["TOB_SEATS"]
            )
            let options = HarnessSpawnOptions(
                background: true,
                timeout: jobTimeout,
                labels: ["tob-daemon-job": job.name],
                template: seat.template,
                sessionTag: "tob-daemon-\(job.name)"
            )
            let cwdURL = job.cwd.isEmpty ? nil : URL(fileURLWithPath: (job.cwd as NSString).expandingTildeInPath, isDirectory: true)
            let (_, turn) = try harness.spawn(
                name: AgentCommandHarness.spawnName(for: seat),
                task: job.task,
                cwd: cwdURL,
                options: options
            )
            let outcome = try harness.wait(turn, timeout: jobTimeout)
            return DaemonJobResult(job: job.name, seat: job.seat, outcome: outcomeWord(outcome), detail: outcomeDetail(outcome))
        } catch {
            return DaemonJobResult(job: job.name, seat: job.seat, outcome: "error", detail: plainReason(error))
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