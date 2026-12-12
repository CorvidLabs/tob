import Foundation

/// One writer per checkout (REQ-core-56, Grok audit 2026-12-07): the git
/// directory is the rendezvous point — not a lock file an agent may skip.
/// `tob harness run` calls `GitWriterGuard.claim(cwd:)` before spawning a
/// worker: when another live agent holds the checkout, the launch is refused
/// with the holder named.
public enum GitWriterGuard {

    public struct Holder: Equatable, Codable {
        public let pid: Int32
        public let cwd: String
        public let recordedAt: Date
        /// The boot identifier the pid was recorded under (REQ-core-56: holder
        /// records are "scoped by pid and boot id"): a record from a previous
        /// boot whose pid a live process has reused must not refuse — pid
        /// reuse across boots is exactly the false-refusal case.
        public let bootID: String?
    }

    public enum GuardError: Error, CustomStringConvertible {
        case held(Holder, checkout: String)

        public var description: String {
            switch self {
            case .held(let holder, let checkout):
                return "checkout \(checkout) is held by another live agent (pid \(holder.pid), cwd \(holder.cwd), since \(holder.recordedAt)) — give the worker its own worktree (one writer per checkout)"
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

    /// Record one holder per live agent: pid + cwd + timestamp. A record whose
    /// pid is dead (or past the staleness bound) is ignored and removed.
    static func liveHolders(in dir: URL, selfPid: Int32) -> [Holder] {
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var live: [Holder] = []
        for entry in entries {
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
}
