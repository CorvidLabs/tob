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
        lastRuns: [String: Date],
        lastSlots: [String: Date] = [:]
    ) -> [DaemonJob] {
        var due: [DaemonJob] = []
        for job in jobs {
            guard let (hour, minute) = job.scheduleTime else { continue }
            guard let todayFire = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else { continue }
            let last = lastRuns[job.name]
            if last == nil && now < todayFire { continue }
            let fire = now >= todayFire ? todayFire : calendar.date(byAdding: .day, value: -1, to: todayFire)!
            // The SLOT a run was for decides "already done", not when the run
            // happened: a catch-up that starts before today's slot is stamped
            // with its real finish time, which can land before the slot and
            // would double-fire at the next tick (live finding: q-3, the
            // 21:30 tick ran morning-facts for the 08:00 slot and a stamp at
            // the tick start hid it). The recorded slot wins; a state file
            // from before slots existed falls back to the run time.
            let stamp = lastSlots[job.name] ?? last
            if let stamp, stamp >= fire { continue }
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
    /// The schedule slot this run was FOR (q-3 finding 1): a catch-up run can
    /// finish at any wall-clock time; the slot, not the finish time, decides
    /// whether the job is due again. Nil in state files from before slots
    /// existed — decoding falls back to the run time.
    public var slot: Date?
    /// The job this run belongs to (q-10): the run history is one flat list, so a
    /// record has to name its own job. Nil in `lastOutcomes`, where the
    /// dictionary key already names it, and in state files written before the
    /// field existed.
    public var job: String?

    public init(at: Date, outcome: String, slot: Date? = nil, job: String? = nil) {
        self.at = at
        self.outcome = outcome
        self.slot = slot
        self.job = job
    }
}

/// The durable per-job run state (`daemon-state.json`). Dates travel as
/// ISO-8601 strings on both sides (synthesized Codable + explicit strategies).
public struct DaemonState: Codable, Sendable, Equatable {
    public var lastRuns: [String: Date]
    public var lastOutcomes: [String: DaemonRunRecord]
    /// Jobs currently in flight (q-3 finding 1): written before the spawn and
    /// cleared after the record, so a reader during a long job sees "running
    /// since …", never a false "never". The facts roll-up read exactly that
    /// false "never" while morning-facts was in flight.
    public var running: [String: Date]
    /// The bounded run history (q-10): one record per job run, oldest first.
    /// `lastRuns`/`lastOutcomes` keep only the newest run per job, so a timeline
    /// of the last few runs — the shape a blank morning needs — had nowhere to
    /// live. Bounded by `historyCap` so a long-lived daemon cannot grow the state
    /// file without limit.
    public var history: [DaemonRunRecord]

    /// How many run records the history keeps; the oldest are dropped past it.
    public static let historyCap = 50

    /// How many of the newest history records the status table renders.
    public static let historyDisplayCount = 5

    public init(lastRuns: [String: Date] = [:], lastOutcomes: [String: DaemonRunRecord] = [:], running: [String: Date] = [:], history: [DaemonRunRecord] = []) {
        self.lastRuns = lastRuns
        self.lastOutcomes = lastOutcomes
        self.running = running
        self.history = history
    }

    /// Append one run record to the bounded history, oldest first, dropping the
    /// oldest entries past `historyCap`.
    public mutating func record(_ record: DaemonRunRecord) {
        history.append(record)
        if history.count > Self.historyCap {
            history.removeFirst(history.count - Self.historyCap)
        }
    }

    private enum CodingKeys: String, CodingKey { case lastRuns, lastOutcomes, running, history }

    /// Lenient decode: state files written before in-flight markers existed
    /// have no `running` key, and a strict decode would classify the whole
    /// state corrupt and re-fire every daily job (corvid-agent PR-#114
    /// review, blocker 1). The same rule covers the q-10 `history` key.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lastRuns = try c.decode([String: Date].self, forKey: .lastRuns)
        lastOutcomes = try c.decode([String: DaemonRunRecord].self, forKey: .lastOutcomes)
        running = try c.decodeIfPresent([String: Date].self, forKey: .running) ?? [:]
        history = try c.decodeIfPresent([DaemonRunRecord].self, forKey: .history) ?? []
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
        // The single-instance lock means any in-flight marker left over from
        // the load belongs to a dead run: clear it and say so, or a killed
        // daemon would show "running since …" forever and hide the real last
        // run (corvid-agent PR-#114 review, should-fix 3).
        for name in state.running.keys {
            appendLog(DaemonJobResult(job: name, seat: "-", schedule: "-", outcome: "interrupted", reason: "stale-in-flight-marker").logLine(now: now))
        }
        state.running = [:]
        try? state.save(url: stateURL)
        let due = DaemonScheduler.dueJobs(now: now, calendar: calendar, jobs: config.jobs, lastRuns: state.lastRuns, lastSlots: Self.slots(from: state.lastOutcomes))
        var results: [DaemonJobResult] = []
        for job in due {
            // Real times, not the tick's start (q-3 finding 1): every job in a
            // tick used to be stamped `now`, so a job that started 28 minutes
            // into the tick was recorded at the tick start — hiding it from
            // readers and double-firing catch-ups whose stamp landed before
            // their own slot.
            let started = Date()
            state.running[job.name] = started
            try? state.save(url: stateURL)
            let result = runJob(job, now: now)
            let finished = Date()
            state.running[job.name] = nil
            state.lastRuns[job.name] = finished
            let record = DaemonRunRecord(
                at: finished,
                outcome: result.outcome,
                slot: Self.slot(for: job, now: now, calendar: calendar),
                job: job.name
            )
            // lastOutcomes stays job-less: the dictionary key already names the
            // job, and the doc contract says the flat history carries it instead.
            state.lastOutcomes[job.name] = DaemonRunRecord(
                at: finished, outcome: result.outcome, slot: record.slot
            )
            // q-10: the flat, bounded timeline the status table and the dashboard
            // render, appended after every job so a crash mid-run keeps it.
            state.record(record)
            results.append(result)
            appendLog(result.logLine(now: finished))
            // Save after every job: a crash mid-run keeps finished jobs recorded.
            try state.save(url: stateURL)
        }
        return results
    }

    /// The schedule slot a run starting at `now` is for: today's slot when it
    /// has passed, else yesterday's (the catch-up shape the scheduler fires).
    private static func slot(for job: DaemonJob, now: Date, calendar: Calendar) -> Date? {
        guard let (hour, minute) = job.scheduleTime else { return nil }
        guard let todayFire = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else { return nil }
        return now >= todayFire ? todayFire : calendar.date(byAdding: .day, value: -1, to: todayFire)
    }

    /// The recorded slots, for the scheduler's already-done check.
    public static func slots(from lastOutcomes: [String: DaemonRunRecord]) -> [String: Date] {
        lastOutcomes.compactMapValues(\.slot)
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
            // REQ-daemon-8: seat refusals are machine-side failures too — one
            // sanitized stderr line (REQ-daemon-6 constrains what it carries).
            let reason = sanitizedReason(error)
            FileHandle.standardError.write(Data("tob daemon: job \(job.name) seat-unresolved: \(reason)\n".utf8))
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "seat-unresolved", detail: reason)
        }
        let options = HarnessSpawnOptions(
            background: true,
            timeout: jobTimeout,
            labels: ["tob-daemon-job": job.name],
            template: seat.template,
            sessionTag: "tob-daemon-\(job.name)"
        )
        let cwdURL = job.cwd.isEmpty ? nil : URL(fileURLWithPath: (job.cwd as NSString).expandingTildeInPath, isDirectory: true)
        let sessionID: H.SessionID
        let turn: H.TurnHandle
        do {
            (sessionID, turn) = try harness.spawn(
                name: AgentCommandHarness.spawnName(for: seat),
                task: job.task,
                cwd: cwdURL,
                options: options
            )
        } catch {
            // REQ-daemon-8: the machine-side error reaches the daemon's stderr
            // error channel — one sanitized line, job + reason only (never task
            // text, cwd, seat output or env, REQ-daemon-6). Without it a spawn
            // failure is invisible: the 2026-12-12 name_taken debug needed a
            // patched build to see what one line would have said.
            let reason = sanitizedReason(error)
            FileHandle.standardError.write(Data("tob daemon: job \(job.name) spawn-failed: \(reason)\n".utf8))
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "spawn-failed", detail: reason)
        }
        do {
            let outcome = try harness.wait(turn, timeout: jobTimeout)
            // REQ-daemon-8: the daemon owns the job's terminal — after the run
            // settles (any outcome) it kills the session, best-effort. A herdr
            // terminal stays alive after its turn finishes, so without the kill
            // the seat's fixed spawn name (tob-<seat>) stays taken and every
            // later run of that seat fails with hc's name_taken (live finding:
            // one success per seat, ever). A kill failure never changes the
            // recorded outcome.
            try? harness.kill(sessionID)
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: outcomeWord(outcome), detail: outcomeDetail(outcome))
        } catch {
            // The wait failed (e.g. the job timeout): the terminal may still be
            // working. Kill it too — the next run needs the name, and a
            // timed-out nightly job should not run forever.
            try? harness.kill(sessionID)
            let reason = sanitizedReason(error)
            FileHandle.standardError.write(Data("tob daemon: job \(job.name) wait-failed: \(reason)\n".utf8))
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "wait-failed", detail: reason)
        }
    }

    /// REQ-daemon-8: the sanitized machine-side reason for the stderr line and
    /// the state-file detail — the error's case and its machine-authored facts
    /// (exit code, hc's JSON error kind), never a verbatim description: a
    /// description can embed the task text and cwd (decodingFailed carries the
    /// full spawn arguments) or raw hc output (hcExitedNonZero), which
    /// REQ-daemon-6 forbids. Newlines are folded and the length bounded so the
    /// stderr line stays one line.
    private func sanitizedReason(_ error: Error) -> String {
        if let harnessError = error as? HarnessError {
            switch harnessError {
            case .hcExitedNonZero(_, let exitCode, let output):
                var reason = "harness: hc exited \(exitCode)"
                if let kind = hcJSONErrorKind(output) { reason += " (\(kind))" }
                return reason
            case .decodingFailed:
                return "harness: could not decode hc output"
            }
        }
        if let daemonError = error as? DaemonError { return DaemonJobResult.sanitize(daemonError.description) ?? "daemon-error" }
        if let seatsError = error as? SeatsError { return DaemonJobResult.sanitize(seatsError.description) ?? "seat-unresolved" }
        return String(describing: type(of: error))
    }

    /// The fixed error vocabulary hc writes as {"kind": ...} on machine
    /// failures (name_taken, permission, ...). Only the kind is carried — the
    /// message could quote arbitrary context.
    private func hcJSONErrorKind(_ output: String) -> String? {
        guard let data = output.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let kind = object["kind"] as? String, !kind.isEmpty else { return nil }
        return kind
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
    }}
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
            // A job in flight reads "running since …", never a false "never"
            // (q-3 finding 1: the facts roll-up read "never" for a job that
            // was mid-run).
            let last: String
            if let started = state.running[job.name] {
                last = "running since " + formatter.string(from: started)
            } else {
                last = state.lastRuns[job.name].map { formatter.string(from: $0) } ?? "never"
            }
            let outcome = state.running[job.name] != nil ? "running" : (state.lastOutcomes[job.name]?.outcome ?? "-")
            lines.append(column(job.name, 20) + column(job.seat, 18) + column(job.schedule, 14) + column(last, 22) + outcome)
        }
        // q-10 (b): the recent runs, oldest first, with their real finish times,
        // jobs and outcomes. An empty history adds nothing, so a state file from
        // before the history keeps the table it always had.
        let recent = Array(state.history.suffix(DaemonState.historyDisplayCount))
        if !recent.isEmpty {
            lines.append("")
            lines.append("recent runs (last \(recent.count) of \(state.history.count)):")
            for record in recent {
                let slot = record.slot.map { " slot " + formatter.string(from: $0) } ?? ""
                lines.append("  \(formatter.string(from: record.at))  \(record.job ?? "-")  \(record.outcome)\(slot)")
            }
        }
        return lines.joined(separator: "\n")
    }

    public static func plain(_ error: Error) -> String {
        if let error = error as? DaemonError { return error.description }
        if let error = error as? SeatsError { return error.description }
        return String(describing: error)
    }
}
