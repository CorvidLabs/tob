import Foundation

/// One writer per checkout (REQ-core-56, Grok audit 2026-12-07): the git
/// directory is the rendezvous point — not a lock file an agent may skip.
/// `tob harness run` calls `GitWriterGuard.claim(cwd:)` before spawning a
/// worker: when another live agent holds the checkout, the launch is refused
/// with the holder named.
public enum GitWriterGuard {

    public struct Holder: Equatable, Codable, Sendable {
        public let pid: Int32
        public let cwd: String
        public let recordedAt: Date
        /// The boot identifier the pid was recorded under (REQ-core-56: holder
        /// records are "scoped by pid and boot id"): a record from a previous
        /// boot whose pid a live process has reused must not refuse — pid
        /// reuse across boots is exactly the false-refusal case.
        public let bootID: String?

        public init(pid: Int32, cwd: String, recordedAt: Date, bootID: String?) {
            self.pid = pid
            self.cwd = cwd
            self.recordedAt = recordedAt
            self.bootID = bootID
        }
    }

    /// A session-scoped hold (REVIEW-q142 F1): the record of a task session
    /// that outlives the process that spawned it. A `task run --bg` launcher
    /// exits right after the spawn, so a pid-keyed record would be pruned the
    /// moment the command returned while the spawned terminal keeps writing
    /// the checkout. The hold is keyed by the session's name or address
    /// instead; its liveness is the session's terminal, which the guard
    /// cannot ask about — the task command layer prunes a settled hold
    /// (terminal gone) before the next claim and refuses while it is live.
    public struct SessionHolder: Equatable, Codable, Sendable {
        /// The spawning process's pid — informational only: a `--bg`
        /// launcher is dead by the time anyone reads the record.
        public let pid: Int32
        public let cwd: String
        /// The holding session's name or address (the task family's label).
        public let session: String
        public let recordedAt: Date
        public let bootID: String?

        public init(pid: Int32, cwd: String, session: String, recordedAt: Date, bootID: String?) {
            self.pid = pid
            self.cwd = cwd
            self.session = session
            self.recordedAt = recordedAt
            self.bootID = bootID
        }
    }

    public enum GuardError: Error, CustomStringConvertible {
        case held(Holder, checkout: String)
        case heldBySession(SessionHolder, checkout: String)
        /// G4 (review of d5f64e8): two session labels can slug to the same
        /// record name ("build.1" and "build_1" both slug to
        /// `session-build_1.json`); a record that names a DIFFERENT session
        /// is that session's hold — never overwritten or pruned by another
        /// label's operation.
        case sessionRecordCollision(existing: String, requested: String, checkout: String)

        public var description: String {
            switch self {
            case .held(let holder, let checkout):
                return "checkout \(checkout) is held by another live agent (pid \(holder.pid), cwd \(holder.cwd), since \(holder.recordedAt)) — give the worker its own worktree (one writer per checkout)"
            case .heldBySession(let holder, let checkout):
                return "checkout \(checkout) is held by live task session '\(holder.session)' (pid \(holder.pid), since \(holder.recordedAt)) — wait for it (tob task wait), stop it (tob task stop), or give the task its own worktree (one writer per checkout)"
            case .sessionRecordCollision(let existing, let requested, let checkout):
                return "checkout \(checkout) already holds a writer record for task session '\(existing)', and '\(requested)' slugs to the same record name — refusing to overwrite another session's hold; wait for it (tob task wait), stop it (tob task stop), or give the task a distinct session name (one writer per checkout)"
            }
        }
    }

    static let staleAfter: TimeInterval = 6 * 60 * 60

    /// The holder-record directory inside the checkout's git dir.
    static func holdersDirectory(gitDir: URL) -> URL {
        gitDir.appendingPathComponent("tob-writers", isDirectory: true)
    }

    /// Resolve the git dir for a working tree (plain checkout or worktree) via
    /// `git rev-parse --absolute-git-dir` — the git directory is the truth the
    /// rule checks, not a lock file the agent decides to take.
    public static func gitDirectory(forCwd cwd: URL, environment: [String: String]) -> URL? {
        var env = environment
        env["LC_ALL"] = "C"
        guard let result = try? Shell.run("git", arguments: ["rev-parse", "--absolute-git-dir"], currentDirectory: cwd, environment: env, timeout: 10),
              result.exitCode == 0 else { return nil }
        let path = result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    static func isPidAlive(_ pid: Int32) -> Bool {
        kill(pid, 0) == 0 || errno == EPERM
    }

    /// This boot's identifier (sysctl kern.boottime): holder records are
    /// scoped by pid AND boot id (REQ-core-56), so a live pid that is a
    /// reuse from a previous boot never stands in for a recorded holder.
    static func currentBootID() -> String {
#if canImport(Darwin)
        var boottime = timeval()
        var size = MemoryLayout<timeval>.size
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]
        if sysctl(&mib, 2, &boottime, &size, nil, 0) == 0 {
            return "\(boottime.tv_sec).\(boottime.tv_usec)"
        }
        return "unknown"
#else
        // Linux publishes the boot time as `btime` in /proc/stat.
        guard let text = try? String(contentsOfFile: "/proc/stat", encoding: .utf8) else { return "unknown" }
        for line in text.split(separator: "\n") where line.hasPrefix("btime ") {
            return String(line.dropFirst("btime ".count))
        }
        return "unknown"
#endif
    }

    /// The session-hold record file name for one session label (F1).
    static func sessionRecordName(session: String) -> String {
        let slug = String(session.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? $0 : "_" })
        return "session-\(slug).json"
    }

    /// Decode one session-hold record (shared by the listing and pruning).
    static func decodeSessionHolder(_ data: Data) -> SessionHolder? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SessionHolder.self, from: data)
    }

    /// Record one holder per live agent: pid + cwd + timestamp. A record whose
    /// pid is dead (or past the staleness bound) is ignored and removed.
    /// Session-scoped holds (`session-*.json`, F1) are NOT pid holders: their
    /// liveness is the holding session's terminal, which only the command
    /// layer can ask about — they are listed by `sessionHolders` and pruned
    /// there (an unreadable one or one from a different boot is removed here
    /// as a backstop; the elapsed-time bound never expires a session hold —
    /// G1, review of d5f64e8).
    static func liveHolders(in dir: URL, selfPid: Int32) -> [Holder] {
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var live: [Holder] = []
        for entry in entries {
            if entry.lastPathComponent.hasPrefix("session-") {
                // G1 (review of d5f64e8): the elapsed-time bound does NOT
                // expire a session hold — its liveness is the holding
                // session's terminal, which only the backend can answer (the
                // command layer's pruneSettledSessionHolds), and a long
                // `--bg` task outliving the bound is normal. A session
                // record is removed here only when it cannot be decoded or
                // was written under a different boot (the machine restarted;
                // the terminal cannot be running).
                if let data = try? Data(contentsOf: entry),
                   let holder = decodeSessionHolder(data),
                   holder.bootID == nil || holder.bootID == currentBootID() {
                    continue
                }
                try? FileManager.default.removeItem(at: entry)
                continue
            }
            guard entry.pathExtension == "json",
                  let data = try? Data(contentsOf: entry) else {
                try? FileManager.default.removeItem(at: entry)
                continue
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            guard let holder = try? decoder.decode(Holder.self, from: data) else {
                // An unreadable record is stale by construction: remove it.
                try? FileManager.default.removeItem(at: entry)
                continue
            }
            let record = URL(fileURLWithPath: entry.path)
            let recordPid = Int32((record.deletingPathExtension().lastPathComponent as NSString).intValue)
            guard isPidAlive(recordPid), holder.recordedAt > Date().addingTimeInterval(-staleAfter) else {
                try? FileManager.default.removeItem(at: record)
                continue
            }
            // A pid alive under a DIFFERENT boot than the record's is a reused
            // pid, not the recorded holder: stale by construction.
            if let holderBoot = holder.bootID, holderBoot != Self.currentBootID() {
                try? FileManager.default.removeItem(at: record)
                continue
            }
            guard recordPid != selfPid else { continue }
            live.append(holder)
        }
        return live
    }

    /// The one-writer check for `tob harness run`: refuse when another live
    /// agent holds the checkout; otherwise record this process as the holder.
    /// The record is written before the directory is listed, so two claims
    /// that would both have seen an empty directory cannot both proceed.
    /// Never throws on probe failure (no git dir, git absent): a checkout that
    /// cannot be probed is not held — the guard degrades honestly.
    ///
    /// The record is this launcher's pid. `release` removes it when
    /// `tob harness run` returns, including when a daemon-owned session keeps
    /// writing after that return. This guard does not follow that session.
    public static func claim(cwd: URL, environment: [String: String], selfPid: Int32 = ProcessInfo.processInfo.processIdentifier) throws {
        guard let gitDir = gitDirectory(forCwd: cwd, environment: environment) else { return }
        let dir = holdersDirectory(gitDir: gitDir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let recordURL = dir.appendingPathComponent("\(selfPid).json", isDirectory: false)
        let record: [String: Any] = ["pid": Int(selfPid), "cwd": cwd.path, "recordedAt": ISO8601DateFormatter().string(from: Date()), "bootID": Self.currentBootID()]
        let payload = try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
        try payload.write(to: recordURL, options: .atomic)
        let holders = liveHolders(in: dir, selfPid: selfPid)
        if let holder = holders.first {
            try? FileManager.default.removeItem(at: recordURL)
            throw GuardError.held(holder, checkout: cwd.path)
        }
    }

    /// Remove this process's holder record (called on the spawn's exit paths).
    public static func release(cwd: URL, environment: [String: String], selfPid: Int32 = ProcessInfo.processInfo.processIdentifier) {
        guard let gitDir = gitDirectory(forCwd: cwd, environment: environment) else { return }
        let recordURL = holdersDirectory(gitDir: gitDir).appendingPathComponent("\(selfPid).json", isDirectory: false)
        try? FileManager.default.removeItem(at: recordURL)
    }

    // MARK: - session-scoped holds (REVIEW-q142 F1)

    /// The live session-scoped holds for a checkout, oldest first. A record
    /// that cannot be decoded or was written under a different boot is
    /// removed and skipped. The elapsed-time staleness bound does NOT apply
    /// (G1, review of d5f64e8): a session hold's liveness is the holding
    /// session's terminal, which only the backend can answer — the command
    /// layer prunes a settled hold before the next claim and refuses while
    /// it is live, so the clock must never silently release a hold whose
    /// session still runs. Liveness of the SESSION itself is the command
    /// layer's call — it alone can ask the backend.
    public static func sessionHolders(cwd: URL, environment: [String: String]) -> [SessionHolder] {
        guard let gitDir = gitDirectory(forCwd: cwd, environment: environment) else { return [] }
        let dir = holdersDirectory(gitDir: gitDir)
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var holders: [SessionHolder] = []
        for entry in entries where entry.lastPathComponent.hasPrefix("session-") && entry.pathExtension == "json" {
            guard let data = try? Data(contentsOf: entry), let holder = decodeSessionHolder(data),
                  holder.bootID == nil || holder.bootID == currentBootID() else {
                try? FileManager.default.removeItem(at: entry)
                continue
            }
            holders.append(holder)
        }
        return holders.sorted { $0.recordedAt < $1.recordedAt }
    }

    /// Move this process's pid record onto a session label (F1): the spawned
    /// terminal outlives the launcher, so the hold must too. The session
    /// record is written BEFORE the pid record is removed, so a concurrent
    /// claimer can never see a checkout with neither record.
    public static func relabel(cwd: URL, environment: [String: String], session: String, selfPid: Int32 = ProcessInfo.processInfo.processIdentifier) throws {
        guard let gitDir = gitDirectory(forCwd: cwd, environment: environment) else { return }
        let dir = holdersDirectory(gitDir: gitDir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let record: [String: Any] = [
            "pid": Int(selfPid),
            "cwd": cwd.path,
            "session": session,
            "recordedAt": ISO8601DateFormatter().string(from: Date()),
            "bootID": currentBootID(),
        ]
        let payload = try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
        let recordURL = dir.appendingPathComponent(sessionRecordName(session: session), isDirectory: false)
        // G4 (review of d5f64e8): "build.1" and "build_1" slug to the same
        // record name — never overwrite a record that names a DIFFERENT
        // session (it is that session's hold); refuse instead.
        if let existing = try? Data(contentsOf: recordURL),
           let holder = decodeSessionHolder(existing),
           holder.session != session {
            throw GuardError.sessionRecordCollision(existing: holder.session, requested: session, checkout: cwd.path)
        }
        try payload.write(to: recordURL, options: .atomic)
        try? FileManager.default.removeItem(at: dir.appendingPathComponent("\(selfPid).json", isDirectory: false))
    }

    /// Remove one session-scoped hold (the command layer prunes a hold whose
    /// session has settled or exited — F1). G4 (review of d5f64e8): when the
    /// record at this label's slug names a DIFFERENT session (a slug
    /// collision), the record is KEPT — another session's hold is never
    /// removed by this label's prune. Returns whether the hold for THIS
    /// session is gone (the record was removed, or none existed); false says
    /// a colliding record was kept.
    @discardableResult
    public static func pruneSession(cwd: URL, environment: [String: String], session: String) -> Bool {
        guard let gitDir = gitDirectory(forCwd: cwd, environment: environment) else { return true }
        let recordURL = holdersDirectory(gitDir: gitDir).appendingPathComponent(sessionRecordName(session: session), isDirectory: false)
        if let data = try? Data(contentsOf: recordURL),
           let holder = decodeSessionHolder(data),
           holder.session != session {
            return false
        }
        try? FileManager.default.removeItem(at: recordURL)
        return true
    }
}
