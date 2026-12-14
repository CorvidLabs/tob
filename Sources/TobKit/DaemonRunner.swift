import Foundation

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
        // Reap-before-spawn (REQ-daemon-reap-1, DAEMON-9): the spawn name is
        // fixed per seat (tob-<seat>), so a prior still-live session under it
        // makes hc refuse the spawn and every later slot for the seat errors
        // spawn-failed (the 2026-12-10..13 bonsai/weekly-facts run). Tear the
        // stale session down first — idempotent at the backend — and treat a
        // reap failure like any other machine-side spawn failure (DAEMON-10).
        let spawnName = AgentCommandHarness.spawnName(for: seat)
        do {
            let stale = try harness.ls().filter {
                $0.state.lowercased() == "live" && $0.name == spawnName
            }
            for ref in stale {
                try harness.kill(ref.address)
            }
            if !stale.isEmpty {
                FileHandle.standardError.write(Data("tob daemon: job \(job.name) reaped \(stale.count) stale session(s) under \(spawnName) before spawn\n".utf8))
            }
        } catch {
            let reason = sanitizedReason(error)
            FileHandle.standardError.write(Data("tob daemon: job \(job.name) spawn-failed: \(reason)\n".utf8))
            return DaemonJobResult(job: job.name, seat: job.seat, schedule: job.schedule, outcome: "error", reason: "spawn-failed", detail: reason)
        }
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
        if let seatsError = error as? SeatsError {
            // REQ-daemon-6: a malformed config line's text must never reach
            // the stderr log or the state detail — the line could carry
            // credential-adjacent material. Name the line number, redact the
            // content; the operator has the file.
            if case .invalidLine(let line, _) = seatsError {
                return "seats config line \(line) is invalid (content redacted)"
            }
            return DaemonJobResult.sanitize(seatsError.description) ?? "seat-unresolved"
        }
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
        return String(describing: type(of: error))
    }

    /// The fixed error vocabulary hc writes as {"kind": ...} on machine
    /// failures (name_taken, permission, ...). Only the kind is carried — the
    /// message could quote arbitrary context — and it passes through the same
    /// fold-and-bound sanitizer, so the stderr line stays one line even if a
    /// future hc kind is hostile.
    private func hcJSONErrorKind(_ output: String) -> String? {
        guard let data = output.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let kind = object["kind"] as? String, !kind.isEmpty else { return nil }
        return DaemonJobResult.sanitize(kind)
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
}
