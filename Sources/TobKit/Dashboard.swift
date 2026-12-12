import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - Model

/// One seat on the local model team, as shown on the dashboard.
public struct DashboardTeamMember: Sendable {
    public let key: String
    public let label: String
    public let modelID: String
    public let seat: String

    public init(key: String, label: String, modelID: String, seat: String) {
        self.key = key
        self.label = label
        self.modelID = modelID
        self.seat = seat
    }

    /// The dashboard row for one roster member (the roster file carries the
    /// template and role the dashboard render does not show).
    public init(_ member: TeamMember) {
        self.init(key: member.key, label: member.label, modelID: member.modelID, seat: member.seat)
    }
}

/// The team the dashboard renders, mapped from one loaded roster.
public func dashboardTeamMembers(from roster: TeamRoster) -> [DashboardTeamMember] {
    roster.members.map(DashboardTeamMember.init)
}

/// The team the dashboard renders: the loaded roster (`team.toml` in the tob
/// config directory, the shipped default when the file is missing) — not a
/// hardcoded constant (the approved change moved the roster into the config
/// file). A computed symbol kept so existing call sites compile: the render
/// entry points (`DashboardRenderer.html`, `DashboardCollector.collect`)
/// take an explicit roster, and `tob dashboard` refuses a malformed file
/// before rendering (`DashboardDefaults.buildOnce` loads through the throwing
/// `TeamRoster.load`), so this fallback only ever answers direct
/// compatibility calls.
public var dashboardTeam: [DashboardTeamMember] {
    dashboardTeamMembers(
        from: TeamRoster.loadOrShippedDefault(
            configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment)))
}

/// Where the dashboard reads its inputs and writes the page.
public struct DashboardPaths: Sendable {
    public var dataDirectory: URL
    /// The agent task to follow, from `task.json` in the data folder; nil hides the task card.
    public var task: DashboardTask?
    public var recallFile: URL
    public var scorecardFile: URL
    public var repo: String

    public var output: URL { dataDirectory.appendingPathComponent("index.html") }
    public var stateFile: URL { dataDirectory.appendingPathComponent("state.json") }

    public static func defaults(dataDirectory: URL? = nil) -> DashboardPaths {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let bakeoff = home.appendingPathComponent("local-ai-bakeoff")
        let data = dataDirectory ?? bakeoff.appendingPathComponent("dashboard")
        return DashboardPaths(
            dataDirectory: data,
            task: DashboardTask.load(from: data.appendingPathComponent("task.json"), home: home.path),
            recallFile: bakeoff.appendingPathComponent("context-tests-2026-11-21/recall.jsonl"),
            scorecardFile: bakeoff.appendingPathComponent("onboarding-2026-11-21/SCORECARD.md"),
            repo: "0xLeif/tob"
        )
    }
}

public struct DashboardAgent: Codable, Sendable, Equatable {
    public let address: String
    public let name: String
    public let agent: String
    public let state: String
    public let cwd: String
}

public struct DashboardDownload: Sendable, Equatable {
    public let label: String
    public let repo: String
    public let size: Double
    public let total: Double
    public let speed: Double?
    public let eta: Double?
    public let state: String

    public var percent: Double { state == "done" ? 100 : min(100, 100 * size / max(total, 1)) }
}

/// One agent task the dashboard follows, read from `task.json` in the data folder:
/// `{"title": "Pi commands", "issue": "#25", "clone": "~/Development/tob-pi-flint",
///   "base": "main", "agent": "w-pi-tob3", "files": "pi-extensions"}`.
public struct DashboardTask: Codable, Sendable, Equatable {
    public var title: String
    public var issue: String?
    /// The agent's clone; `~` is expanded.
    public var clone: String
    /// The commit or branch the work started from; commits after it are listed.
    public var base: String
    /// The hc terminal name of the agent doing the work.
    public var agent: String?
    /// A folder in the clone whose files are listed.
    public var files: String?

    public static func load(from url: URL, home: String) -> DashboardTask? {
        guard let data = try? Data(contentsOf: url), var task = try? JSONDecoder().decode(DashboardTask.self, from: data) else { return nil }
        if task.clone.hasPrefix("~") { task.clone = home + task.clone.dropFirst() }
        return task
    }
}

/// Pi's session folder name for a working directory: `/a/b-c` → `--a-b-c--`.
public func dashboardPiSessionFolder(forCwd cwd: String) -> String {
    let trimmed = cwd.hasPrefix("/") ? String(cwd.dropFirst()) : cwd
    return "--" + trimmed.replacingOccurrences(of: "/", with: "-") + "--"
}

public struct DashboardPiTask: Sendable {
    public var title = ""
    public var issue: String?
    public var agent: String?
    public var configured = false
    public var commits: [String] = []
    public var changedFiles = 0
    public var files: [String] = []
    public var steps = 0
    public var lastActivity: Date?
    public var recentStep = ""
}

public struct DashboardRecall: Sendable, Equatable {
    public let model: String
    public let target: Int
    public let correct: Bool
    public let seconds: Double
}

public struct DashboardRating: Sendable {
    public let name: String
    public let values: [Int?]
    public let gates: String
}

public struct DashboardNotes: Codable, Sendable {
    public var now: [String] = []
    public var next: [String] = []
    public var done: [String] = []
}

public struct DashboardGitHub: Codable, Sendable {
    public struct PR: Codable, Sendable { public let number: Int; public let title: String; public let isDraft: Bool? }
    public struct Run: Codable, Sendable { public let displayTitle: String?; public let status: String?; public let conclusion: String?; public let headBranch: String? }
    public var prs: [PR] = []
    public var runs: [Run] = []
    public var openIssues = 0
    public var checkedAt: Double = 0
}

public struct DashboardHistoryPoint: Codable, Sendable, Equatable {
    public let t: Double
    public let memoryGiB: Double
    public let active: Int
}

/// Values kept between rebuilds: download byte samples (for speed), history, the GitHub cache.
public struct DashboardState: Codable, Sendable {
    public struct ByteSample: Codable, Sendable { public let bytes: Double; public let t: Double }
    public var downloads: [String: ByteSample] = [:]
    /// The last 15 minutes of samples per download. Optional so older state files still decode.
    public var downloadWindows: [String: [ByteSample]]?
    public var history: [DashboardHistoryPoint] = []
    public var github: DashboardGitHub?
    public init() {}
}

public struct DashboardSnapshot: @unchecked Sendable {
    public var generatedAt = Date()
    public var server: OmlxServerStatus?
    /// The model ids the local server serves (its `/v1/models` list): empty
    /// when unknown (server down or not collected), and then no roster row is
    /// marked unseated — a render never guesses the server's state.
    public var servedModels: [String] = []
    public var usage: [OmlxUsageModel] = []
    public var cache: OmlxCacheInfo?
    public var agents: [DashboardAgent] = []
    public var downloads: [DashboardDownload] = []
    public var pi = DashboardPiTask()
    public var recall: [DashboardRecall] = []
    public var ratingAreas: [String] = []
    public var ratings: [DashboardRating] = []
    public var notes = DashboardNotes()
    public var github = DashboardGitHub()
    public var comfyUp = false
    public var diskFreeBytes: Double = 0
    public var history: [DashboardHistoryPoint] = []
    /// The daemon's bounded run history (q-9; the data `tob daemon status`
    /// renders): newest last in the state file, rendered newest-first.
    public var daemonRuns: [DashboardDaemonRun] = []
    /// The daily usage history collapsed per day (REQ-dashboard-4, q-13-2):
    /// oldest first, empty when the history file holds no day.
    public var usageTrend: [DashboardUsageDay] = []
    public var party = DashboardParty()  // REQ-dashboard-5: empty roster or no history = no card
    public init() {}
}

/// One daemon job run for the dashboard panel (q-9). Dates travel as epoch
/// seconds; zero means unknown (a lenient decode never invents a time).
public struct DashboardDaemonRun: Sendable, Equatable {
    public var job: String
    public var outcome: String
    public var at: Date
    public var slot: Date?
    public init(job: String, outcome: String, at: Date, slot: Date? = nil) {
        self.job = job
        self.outcome = outcome
        self.at = at
        self.slot = slot
    }
}

// MARK: - Pure helpers (tested)

/// Which team model an hc terminal's Pi agent runs on, judged from its name.
/// The fragments are the shipped default roster's keys and families; a roster
/// with other keys still renders its rows, and its agents group only under the
/// default vocabulary (the diagram indexes by team key).
public func dashboardModelKey(for agent: DashboardAgent) -> String? {
    guard agent.agent == "pi" else { return nil }
    let name = agent.name.lowercased()
    if name.contains("glm") || name.hasPrefix("orch") || name.hasPrefix("lead") { return "glm" }
    if name.contains("qwen") || name.hasPrefix("chk") || name.hasPrefix("check") { return "qwen" }
    if name.contains("bonsai") || name.contains("ternary") { return "bonsai" }
    return "qwen" // an unmatched name degrades to the general seat, a real row
}

/// A download's state from its log, reading only the lines after the last `START`,
/// so a restarted download isn't reported as failed because of an earlier attempt.
public func dashboardDownloadStatus(log: String, dir: String, repo: String, running: String) -> String {
    let lastRun = log.range(of: "START", options: .backwards).map { String(log[$0.lowerBound...]) } ?? String(log.suffix(2000))
    if lastRun.contains("DONE_\(dir)") { return "done" }
    if lastRun.contains("FAILED") { return "failed" }
    return running.contains(repo) ? "downloading" : "stopped"
}

/// Keep the byte samples from the last 15 minutes, and return the oldest one as the
/// baseline for the speed. The hf client writes each shard only when it finishes, so
/// the folder grows in steps and a one-minute sample swings between 0 and a burst.
public func dashboardRateWindow(_ samples: [DashboardState.ByteSample], now: Double, window: Double = 900) -> (kept: [DashboardState.ByteSample], baseline: DashboardState.ByteSample?) {
    let kept = samples.filter { now - $0.t <= window && $0.t < now }
    return (kept, kept.first)
}

/// Download speed (bytes/s) and time left (s) from two byte samples.
public func dashboardDownloadRate(size: Double, total: Double, previous: DashboardState.ByteSample?, now: Double) -> (speed: Double?, eta: Double?) {
    guard let previous, now > previous.t, size >= previous.bytes else { return (nil, nil) }
    let speed = (size - previous.bytes) / (now - previous.t)
    guard speed > 0 else { return (speed, nil) }
    return (speed, max(0, total - size) / speed)
}

/// Keep the last three hours of history, at most 180 points.
public func dashboardTrimHistory(_ history: [DashboardHistoryPoint], now: Double) -> [DashboardHistoryPoint] {
    Array(history.filter { now - $0.t < 3 * 3600 }.suffix(180))
}

/// Parse the model rows of SCORECARD.md for the given areas (team models
/// only). The team filter derives from the roster's name tokens (each member
/// label and its family prefix) — `nil` takes the shipped default's tokens,
/// so the pure helper stays testable without a config file.
public func dashboardParseScorecard(_ text: String, areas: [String], teamNames: [String]? = nil) -> [DashboardRating] {
    let tokens = teamNames ?? TeamRoster.shippedDefault.scorecardTokens
    let table = text.components(separatedBy: "## How").first ?? text
    let lines = table.split(separator: "\n").map(String.init).filter { $0.hasPrefix("|") }
    guard lines.count > 2 else { return [] }
    func cells(_ line: String) -> [String] {
        line.trimmingCharacters(in: CharacterSet(charactersIn: "|")).components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    }
    let header = cells(lines[0])
    return lines.dropFirst(2).compactMap { line in
        let c = cells(line)
        guard let name = c.first, tokens.contains(where: { name.contains($0) }) else { return nil }
        let values: [Int?] = areas.map { area in
            guard let i = header.firstIndex(of: area), i < c.count else { return nil }
            return Int(c[i].components(separatedBy: "%").first ?? "")
        }
        let gates = header.firstIndex(of: "Gates & safety").flatMap { $0 < c.count ? c[$0].replacingOccurrences(of: "**", with: "") : nil } ?? ""
        return DashboardRating(name: name, values: values, gates: gates)
    }
}

/// Parse recall.jsonl, keeping the first (uncached) result per model and size.
public func dashboardParseRecall(_ text: String) -> [DashboardRecall] {
    var seen = Set<String>(), out: [DashboardRecall] = []
    for line in text.split(separator: "\n") {
        guard let data = line.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let model = obj["model"] as? String, let target = obj["target"] as? Int, let correct = obj["correct"] as? Bool else { continue }
        let key = "\(model)|\(target)"
        if seen.insert(key).inserted {
            out.append(DashboardRecall(model: model, target: target, correct: correct, seconds: (obj["seconds"] as? Double) ?? 0))
        }
    }
    return out
}

// MARK: - Collector

public enum DashboardCollector {
    static let ratingAreas = ["Tool calls", "Chough", "SpecSync", "Code", "Swift", "Review accuracy", "Writing accuracy"]

    /// Find an executable on PATH, then in the usual install folders.
    static func tool(_ name: String) -> String? {
        if let found = OmlxClient.resolveTool(name) { return found }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"]
            .map { "\($0)/\(name)" }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static func run(_ name: String, _ args: [String]) -> String {
        guard let path = tool(name), let r = try? Shell.run(path, arguments: args), r.exitCode == 0 else { return "" }
        return r.standardOutput
    }

    public static func collect(paths: DashboardPaths, client: OmlxClient, state: inout DashboardState, roster: TeamRoster = TeamRoster.loadOrShippedDefault(configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))) async -> DashboardSnapshot {
        var s = DashboardSnapshot()
        let now = Date().timeIntervalSince1970
        s.server = try? await client.fetchStatus()
        s.servedModels = ((try? await client.fetchModels())?.models ?? []).compactMap { $0.id }
        s.usage = (try? await client.fetchUsage(range: "today"))?.models ?? []
        s.cache = await client.cacheInfo()
        s.agents = agents()
        s.downloads = downloads(paths: paths, state: &state, now: now)
        s.pi = piTask(paths: paths)
        s.recall = (try? String(contentsOf: paths.recallFile, encoding: .utf8)).map(dashboardParseRecall) ?? []
        s.ratingAreas = ratingAreas
        s.ratings = (try? String(contentsOf: paths.scorecardFile, encoding: .utf8)).map { dashboardParseScorecard($0, areas: ratingAreas, teamNames: roster.scorecardTokens) } ?? []
        if let data = try? Data(contentsOf: paths.dataDirectory.appendingPathComponent("notes.json")),
           let notes = try? JSONDecoder().decode(DashboardNotes.self, from: data) { s.notes = notes }
        s.github = github(repo: paths.repo, state: &state, now: now)
        s.daemonRuns = daemonRuns(stateDirectory: DaemonCore.stateDirectoryURL(config: nil))
        let usageFile = OmlxUsageHistory.fileURL(env: ProcessInfo.processInfo.environment["TOB_USAGE"], home: URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true))
        s.usageTrend = usageTrend(at: usageFile)
        s.party = party(env: ProcessInfo.processInfo.environment, usageURL: usageFile)
        s.comfyUp = await comfyUp()
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
           let free = attrs[.systemFreeSize] as? NSNumber { s.diskFreeBytes = free.doubleValue }
        state.history.append(DashboardHistoryPoint(t: now, memoryGiB: (s.server?.modelMemoryUsed ?? 0) / 1_073_741_824, active: s.server?.activeRequests ?? 0))
        state.history = dashboardTrimHistory(state.history, now: now)
        s.history = state.history
        return s
    }

    /// The daemon's bounded run history, read leniently from
    /// `daemon-state.json` (q-9): a file with no `history` key, or no file at
    /// all, is NO runs — never an error, never a guess. Newest last in the
    /// file; the renderer shows newest-first.
    static func daemonRuns(stateDirectory: URL) -> [DashboardDaemonRun] {
        let url = stateDirectory.appendingPathComponent("daemon-state.json", isDirectory: false)
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let history = obj["history"] as? [[String: Any]] else { return [] }
        let stamp = ISO8601DateFormatter()
        stamp.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        return history.compactMap { entry in
            guard let job = entry["job"] as? String,
                  let outcome = entry["outcome"] as? String else { return nil }
            func date(_ key: String) -> Date? {
                guard let raw = entry[key] as? String else { return nil }
                return stamp.date(from: raw) ?? plain.date(from: raw)
            }
            // A record with no parseable finish time is still a run: epoch 0
            // renders as an unknown-time dash rather than dropping the row.
            let at = date("at") ?? Date(timeIntervalSince1970: 0)
            return DashboardDaemonRun(job: job, outcome: outcome, at: at, slot: date("slot"))
        }
    }

    static func agents() -> [DashboardAgent] {
        guard let data = run("hc", ["ls"]).data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let terminals = obj["terminals"] as? [[String: Any]] else { return [] }
        let home = NSHomeDirectory()
        return terminals.compactMap { t in
            let status = t["status"]
            let state = ((status as? [String: Any])?["state"] as? String) ?? (status as? String) ?? (t["state"] as? String) ?? "?"
            guard ["working", "idle", "blocked"].contains(state) else { return nil }
            return DashboardAgent(address: t["address"] as? String ?? "?", name: (t["name"] as? String) ?? (t["agent"] as? String) ?? "?",
                                  agent: t["agent"] as? String ?? "", state: state,
                                  cwd: (t["cwd"] as? String ?? "").replacingOccurrences(of: home, with: "~"))
        }
    }

    static func downloads(paths: DashboardPaths, state: inout DashboardState, now: Double) -> [DashboardDownload] {
        guard let data = try? Data(contentsOf: paths.dataDirectory.appendingPathComponent("downloads.json")),
              let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        let running = run("pgrep", ["-fl", "bin/hf download"])
        let home = FileManager.default.homeDirectoryForCurrentUser
        var samples: [String: DashboardState.ByteSample] = [:]
        var windows: [String: [DashboardState.ByteSample]] = [:]
        let result: [DashboardDownload] = list.compactMap { item in
            guard let repo = item["repo"] as? String, let dir = item["dir"] as? String else { return nil }
            let total = (item["total_bytes"] as? Double) ?? Double(item["total_bytes"] as? Int ?? 0)
            let folder = home.appendingPathComponent(".omlx/models/\(dir)")
            var size: Double = 0
            if let e = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey]) {
                for case let url as URL in e { size += Double((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
            }
            let log = (try? String(contentsOf: home.appendingPathComponent(".omlx/download-\(dir).log"), encoding: .utf8)) ?? ""
            let st = dashboardDownloadStatus(log: String(log.suffix(4000)), dir: dir, repo: repo, running: running)
            let window = dashboardRateWindow(state.downloadWindows?[dir] ?? [], now: now)
            let rate = st == "done" ? (nil, nil) : dashboardDownloadRate(size: size, total: total, previous: window.baseline, now: now)
            let sample = DashboardState.ByteSample(bytes: size, t: now)
            samples[dir] = sample
            // A shrinking folder means a fresh start: drop the old samples.
            windows[dir] = (window.baseline.map { size < $0.bytes } ?? false) ? [sample] : window.kept + [sample]
            return DashboardDownload(label: (item["label"] as? String) ?? dir, repo: repo, size: size, total: total, speed: rate.0, eta: rate.1, state: st)
        }
        state.downloads = samples
        state.downloadWindows = windows
        return result
    }

    static func piTask(paths: DashboardPaths) -> DashboardPiTask {
        var p = DashboardPiTask()
        guard let task = paths.task else { return p }
        p.title = task.title
        p.issue = task.issue
        p.agent = task.agent
        p.configured = true
        let clone = task.clone
        p.commits = run("git", ["-C", clone, "log", "--oneline", "\(task.base)..HEAD"]).split(separator: "\n").map(String.init)
        p.changedFiles = run("git", ["-C", clone, "status", "--porcelain"]).split(separator: "\n").count
        if let folder = task.files {
            p.files = ((try? FileManager.default.contentsOfDirectory(atPath: URL(fileURLWithPath: clone).appendingPathComponent(folder).path)) ?? []).sorted()
        }
        let sessions = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".pi/agent/sessions/" + dashboardPiSessionFolder(forCwd: clone))
        let files = ((try? FileManager.default.contentsOfDirectory(at: sessions, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension == "jsonl" }
        guard let latest = files.max(by: { mdate($0) < mdate($1) }), let text = try? String(contentsOf: latest, encoding: .utf8) else { return p }
        p.lastActivity = mdate(latest)
        for line in text.split(separator: "\n") {
            guard let obj = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  let message = obj["message"] as? [String: Any], message["role"] as? String == "assistant",
                  let content = message["content"] as? [[String: Any]] else { continue }
            for c in content where c["type"] as? String == "toolCall" {
                p.steps += 1
                let a = c["arguments"] as? [String: Any] ?? [:]
                if let step = (a["command"] as? String) ?? (a["path"] as? String) ?? (a["file_path"] as? String) {
                    p.recentStep = String((step.split(separator: "\n").first ?? "").prefix(90))
                }
            }
        }
        return p
    }

    static func mdate(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    static func github(repo: String, state: inout DashboardState, now: Double) -> DashboardGitHub {
        if let cached = state.github, now - cached.checkedAt < 240 { return cached }
        var g = DashboardGitHub(checkedAt: now)
        let dec = JSONDecoder()
        g.prs = (try? dec.decode([DashboardGitHub.PR].self, from: Data(run("gh", ["pr", "list", "-R", repo, "--state", "open", "--json", "number,title,isDraft"]).utf8))) ?? []
        g.runs = (try? dec.decode([DashboardGitHub.Run].self, from: Data(run("gh", ["run", "list", "-R", repo, "-L", "2", "--json", "displayTitle,status,conclusion,headBranch"]).utf8))) ?? []
        let issues = run("gh", ["issue", "list", "-R", repo, "--state", "open", "--limit", "100", "--json", "number"])
        g.openIssues = ((try? JSONSerialization.jsonObject(with: Data(issues.utf8))) as? [Any])?.count ?? 0
        state.github = g
        return g
    }

    static func comfyUp() async -> Bool {
        var req = URLRequest(url: URL(string: "http://127.0.0.1:8188/system_stats")!)
        req.timeoutInterval = 3
        guard let (_, resp) = try? await URLSession.shared.data(for: req) else { return false }
        return (resp as? HTTPURLResponse)?.statusCode == 200
    }
}

// MARK: - Renderer

public enum DashboardRenderer {
    static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;").replacingOccurrences(of: "'", with: "&#39;")
    }

    static func f(_ v: Double, _ digits: Int = 0) -> String { String(format: "%.\(digits)f", v) }
    static func gib(_ bytes: Double?) -> Double { (bytes ?? 0) / 1_073_741_824 }

    static func ago(_ date: Date?, now: Date) -> String {
        guard let date else { return "—" }
        let s = max(0, now.timeIntervalSince(date))
        return s < 90 ? "\(Int(s))s ago" : (s < 5400 ? "\(Int(s / 60))m ago" : "\(f(s / 3600, 1))h ago")
    }

    /// A status chip: icon + label, never color alone.
    public static func chip(_ state: String) -> String {
        let map: [String: (String, String, String)] = [
            "working": ("good", "●", "working"), "idle": ("muted", "○", "idle"), "blocked": ("warn", "▲", "blocked"),
            "done": ("good", "✓", "done"), "downloading": ("good", "↓", "downloading"), "failed": ("crit", "✕", "failed"),
            "stopped": ("warn", "▲", "stopped"), "up": ("good", "●", "up"), "down": ("crit", "✕", "down"), "not running": ("muted", "○", "not running"),
            "error": ("crit", "✕", "error"), "interrupted": ("warn", "▲", "interrupted"),
        ]
        let (cls, icon, label) = map[state] ?? ("muted", "○", state)
        return "<span class='chip \(cls)'>\(icon) \(esc(label))</span>"
    }

    /// Single-series horizontal bars in HTML: one color, direct value labels, a hover title per bar.
    public static func barChart(_ items: [(String, Double)], unit: String, format: (Double) -> String) -> String {
        guard !items.isEmpty else { return "<p class=muted>No data yet.</p>" }
        let mx = max(items.map(\.1).max() ?? 1, 1e-9)
        return "<div class=bars>" + items.map { item in
            "<div class=brow title='\(esc(item.0)): \(format(item.1)) \(unit)'><span class=bl>\(esc(item.0))</span>"
                + "<span class=bt><span class=bf style='width:\(f(max(1.5, 100 * item.1 / mx), 1))%'></span></span><span class=bv>\(format(item.1))</span></div>"
        }.joined() + "</div>"
    }

    /// A single-series line over time with a soft area, the last value labeled, and a hover title per point.
    public static func sparkline(_ points: [(Double, Double)], label: String, unit: String, format: (Double) -> String) -> String {
        let head = "<div class=sparkhead><span>\(esc(label))"
        guard points.count >= 2 else {
            return "<div class=spark>\(head)</span><b>\(points.last.map { format($0.1) + " " + unit } ?? "—")</b></div><p class=muted>Collecting…</p></div>"
        }
        let w = 300.0, h = 44.0, pad = 3.0
        let t0 = points.map(\.0).min()!, t1 = points.map(\.0).max()!, hi = max((points.map(\.1).max() ?? 1) * 1.15, 1e-9)
        func x(_ t: Double) -> Double { pad + (w - 2 * pad) * (t - t0) / max(t1 - t0, 1) }
        func y(_ v: Double) -> Double { h - pad - (h - 2 * pad) * v / hi }
        let path = points.enumerated().map { "\($0.offset == 0 ? "M" : "L")\(f(x($0.element.0), 1)),\(f(y($0.element.1), 1))" }.joined(separator: " ")
        let area = path + " L\(f(x(t1), 1)),\(f(h - pad)) L\(f(x(t0), 1)),\(f(h - pad)) Z"
        let tf = DateFormatter(); tf.dateFormat = "HH:mm"
        let hits = points.map { "<circle cx='\(f(x($0.0), 1))' cy='\(f(y($0.1), 1))' r='5' class=hit><title>\(tf.string(from: Date(timeIntervalSince1970: $0.0))): \(format($0.1)) \(unit)</title></circle>" }.joined()
        let last = points.last!
        return "<div class=spark>\(head) <i class=muted>· last \(Int((t1 - t0) / 60)) min</i></span><b>\(format(last.1)) \(unit)</b></div>"
            + "<svg viewBox='0 0 \(Int(w)) \(Int(h))' class=spk preserveAspectRatio=none><line x1='\(f(pad))' x2='\(f(w - pad))' y1='\(f(h - pad))' y2='\(f(h - pad))' class=base />"
            + "<path d='\(area)' class=area /><path d='\(path)' class=line /><circle cx='\(f(x(last.0), 1))' cy='\(f(y(last.1), 1))' r='3.5' class=dot />\(hits)</svg></div>"
    }

    /// A sequential single-hue heat cell; the number is always printed.
    public static func heatCell(_ value: Int?) -> String {
        guard let value else { return "<td class=muted>—</td>" }
        let a = 0.10 + 0.55 * min(1, max(0, Double(value) / 100))
        return "<td class=h style='background:rgba(57,135,229,\(f(a, 2)));color:\(a > 0.5 ? "#fff" : "var(--ink)")' title='\(value)%'>\(value)</td>"
    }

    static func nodeDiagram(_ s: DashboardSnapshot, roster: TeamRoster = TeamRoster.loadOrShippedDefault(configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))) -> String {
        let loaded = Set(s.server?.loadedModels ?? [])
        // A row the server does not serve is marked unseated, never dropped:
        // the operator sees the drift between the roster file and the server.
        // An empty served list means unknown (server down or not collected),
        // and then nothing is marked — the render never guesses.
        let unseated: Set<String> = s.servedModels.isEmpty ? [] : roster.unseatedKeys { s.servedModels.contains($0) }
        let usage = Dictionary(s.usage.compactMap { u in u.modelId.map { ($0, u) } }, uniquingKeysWith: { a, _ in a })
        var byModel: [String: [DashboardAgent]] = [:]
        for a in s.agents { if let k = dashboardModelKey(for: a) { byModel[k, default: []].append(a) } }
        var o = "<svg viewBox='0 0 620 300' class='chart nodes' role=img aria-label='Team and server diagram'>"
        o += "<defs><marker id=arr viewBox='0 0 10 10' refX=9 refY=5 markerWidth=6 markerHeight=6 orient=auto-start-reverse><path d='M0,0 L10,5 L0,10 z' class=arrowhead /></marker></defs>"
        func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ title: String, _ sub: String, _ cls: String, _ tip: String? = nil) -> String {
            "<g class='node \(cls)'><title>\(esc(tip ?? title))</title><rect x='\(x)' y='\(y)' width='\(w)' height='\(h)' rx='9' />"
                + "<text x='\(x + 10)' y='\(y + 18)' class=nt>\(esc(title))</text><text x='\(x + 10)' y='\(y + 33)' class=ns>\(esc(sub))</text></g>"
        }
        func edge(_ x1: Int, _ y1: Int, _ x2: Int, _ y2: Int, dashed: Bool = false) -> String {
            "<path d='M\(x1),\(y1) C\((x1 + x2) / 2),\(y1) \((x1 + x2) / 2),\(y2) \(x2),\(y2)' class='edge\(dashed ? " dashed" : "")' marker-end='url(#arr)' />"
        }
        // The coordinator node renders the roster's orchestrator member —
        // never a hardcoded model name. Leif's team table (2026-12-07): GLM
        // orchestrates; no Herdr template runs Claude (the retired line says
        // so), and the old hardcoded "Claude · coordinator" box named a
        // coordinator the team no longer has (Leif, 2026-12-10 evening).
        let coordinator = roster.members.first { $0.role == "orchestrator" } ?? roster.members.first
        o += box(6, 112, 100, 44, "Leif", "decides gates", "you") + edge(106, 134, 124, 134)
        o += box(124, 112, 116, 44, coordinator?.label ?? "—", coordinator?.role ?? "orchestrator", "coord",
                 coordinator.map { "\($0.label) · \($0.seat)" }) + edge(240, 134, 258, 134)
        let up = s.server != nil
        o += box(258, 104, 112, 60, "oMLX :8000", "\(s.server?.activeRequests ?? 0) active · \(f(gib(s.server?.modelMemoryUsed))) GiB", "server\(up ? "" : " down")")
        o += "<text x='268' y='158' class=ns>\(up ? "● up" : "✕ down")</text>"
        // The diagram boxes the first three members (the layout carries three
        // rows); the recall table below renders every member.
        for (member, y) in zip(roster.members, [14, 112, 210]) {
            let isLoaded = loaded.contains(member.modelID)
            let isUnseated = unseated.contains(member.key)
            let u = usage[member.modelID]
            let tip = "\(member.label) (\(member.modelID)) · \(member.seat)\(isUnseated ? " · (unseated) — the server does not serve this id" : "") · \(isLoaded ? "loaded" : "not loaded") · today \(u?.requests ?? 0) requests, \(Int(u?.completionTokens ?? 0)) output tokens"
            o += edge(370, 134, 384, y + 26) + box(384, y, 150, 52, member.label, isUnseated ? "\(member.seat) (unseated)" : member.seat, "model \(isLoaded ? "on" : "off")", tip)
            o += "<text x='394' y='\(y + 47)' class=ns>\(isUnseated ? "✕ (unseated)" : (isLoaded ? "● loaded" : "○ not loaded"))</text>"
            for (j, a) in (byModel[member.key] ?? []).prefix(3).enumerated() {
                let ay = y + 2 + j * 17
                o += "<g class='agent \(a.state)'><title>\(esc(a.name)) (\(a.address)) · \(a.state) · \(esc(a.cwd))</title>"
                    + "<line x1='534' y1='\(y + 26)' x2='540' y2='\(ay + 7)' class=edge /><rect x='540' y='\(ay)' width='76' height='14' rx='7' />"
                    + "<text x='547' y='\(Double(ay) + 10.5)' class=at>\(a.state == "working" ? "●" : "○") \(esc(String(a.name.prefix(11))))</text></g>"
            }
        }
        for (i, d) in s.downloads.prefix(3).enumerated() {
            let x = 124 + i * 82, y = 214
            o += "<g class='node dl'><title>\(esc(d.repo)) · \(f(d.percent))% · \(d.state)</title><rect x='\(x)' y='\(y)' width='76' height='40' rx='8' />"
                + "<rect x='\(x + 6)' y='\(y + 28)' width='64' height='5' rx='2.5' class=track /><rect x='\(x + 6)' y='\(y + 28)' width='\(f(64 * d.percent / 100, 1))' height='5' rx='2.5' class=s1 />"
                + "<text x='\(x + 6)' y='\(y + 14)' class=at>\(esc(String(d.label.prefix(12))))</text><text x='\(x + 6)' y='\(y + 25)' class=ns>\(f(d.percent))% \(d.state == "done" ? "✓" : "↓")</text></g>"
        }
        if !s.downloads.isEmpty { o += "<path d='M290,214 C290,190 316,190 316,164' class='edge dashed' marker-end='url(#arr)' />" }
        o += box(6, 214, 110, 40, "ComfyUI :8188", s.comfyUp ? "● up" : "○ off", "server\(s.comfyUp ? "" : " off")")
        return o + "</svg>"
    }

    /// Overall health for the tab: "good", "warn" or "crit".
    public static func health(_ s: DashboardSnapshot) -> String {
        if s.server == nil { return "crit" }
        if s.downloads.contains(where: { $0.state == "failed" || $0.state == "stopped" }) { return "warn" }
        if let last = s.pi.lastActivity, let agent = s.pi.agent, s.agents.contains(where: { $0.name == agent && $0.state == "working" }),
           s.generatedAt.timeIntervalSince(last) > 900 { return "warn" }
        return "good"
    }

    /// The tab icon: a small blue chart with a status dot, as an inline SVG data URI.
    public static func favicon(health: String) -> String {
        let dot = ["good": "#0ca30c", "warn": "#fab219", "crit": "#d03b3b"][health] ?? "#898781"
        let svg = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64'><rect x='2' y='6' width='56' height='56' rx='14' fill='#2a78d6'/>"
            + "<rect x='13' y='36' width='8' height='16' rx='2' fill='#fff'/><rect x='27' y='26' width='8' height='26' rx='2' fill='#fff'/>"
            + "<rect x='41' y='18' width='8' height='34' rx='2' fill='#fff' opacity='.85'/><circle cx='52' cy='12' r='11' fill='\(dot)' stroke='#fff' stroke-width='4'/></svg>"
        let encoded = svg.replacingOccurrences(of: "%", with: "%25").replacingOccurrences(of: "#", with: "%23")
            .replacingOccurrences(of: "<", with: "%3C").replacingOccurrences(of: ">", with: "%3E").replacingOccurrences(of: "\"", with: "%22")
        return "data:image/svg+xml,\(encoded)"
    }

    /// The tab title: a status mark and how many agents are working.
    public static func tabTitle(_ s: DashboardSnapshot, health: String) -> String {
        let mark = ["good": "✓", "warn": "!", "crit": "✕"][health] ?? "·"
        let working = s.agents.filter { $0.state == "working" && $0.agent == "pi" }.count
        let downloading = s.downloads.filter { $0.state == "downloading" }.count
        var parts = ["\(working) working"]
        if downloading > 0 { parts.append("\(downloading) ↓") }
        if s.server == nil { parts = ["oMLX down"] }
        return "\(mark) \(parts.joined(separator: " · ")) · Local AI"
    }

    public static func html(_ s: DashboardSnapshot, roster: TeamRoster = TeamRoster.loadOrShippedDefault(configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment))) -> String {
        let now = s.generatedAt
        // The name map derives from the loaded roster (served id → family
        // prefix); historic ids (no longer seated) keep readable labels
        // instead of a raw id prefix.
        let historic: [String: String] = ["GLM-5.3-Flash-oQ6e-mtp": "GLM 6-bit", "Qwen3.8-27B-oQ6e-mtp": "Qwen3.8 (historic)", "flint-oQ4e": "Flint (historic)"]
        let short = historic.merging(
            Dictionary(roster.members.map { ($0.modelID, $0.labelPrefix) }, uniquingKeysWith: { _, loaded in loaded }),
            uniquingKeysWith: { _, loaded in loaded })
        func name(_ id: String?) -> String { short[id ?? ""] ?? String((id ?? "?").prefix(14)) }
        // A row the server does not serve is marked unseated, never dropped.
        let unseated: Set<String> = s.servedModels.isEmpty ? [] : roster.unseatedKeys { s.servedModels.contains($0) }
        let srv = s.server
        let tokensToday = s.usage.reduce(0) { $0 + ($1.completionTokens ?? 0) }
        let requestsToday = s.usage.reduce(0) { $0 + ($1.requests ?? 0) }
        let dlTotal = max(s.downloads.reduce(0) { $0 + $1.total }, 1)
        let dlDone = s.downloads.reduce(0) { $0 + ($1.state == "done" ? $1.total : $1.size) }
        let working = s.agents.filter { $0.state == "working" && $0.agent == "pi" }.count
        let piState = s.pi.agent.flatMap { agent in s.agents.first { $0.name == agent }?.state } ?? "not running"
        let taskLabel = s.pi.configured ? s.pi.title + (s.pi.issue.map { " (\($0))" } ?? "") : "Task"
        let kpis: [(String, String, String)] = [
            ("oMLX", chip(srv != nil ? "up" : "down"), "up \(f((srv?.uptimeSeconds ?? 0) / 3600, 1)) h"),
            ("Model memory", "\(f(gib(srv?.modelMemoryUsed)))<small class=muted> / \(f(gib(srv?.modelMemoryMax))) GiB</small>", "\(srv?.loadedModels?.count ?? 0) models loaded"),
            ("Requests now", "\(srv?.activeRequests ?? 0)", "\(srv?.waitingRequests ?? 0) waiting"),
            ("Agents working", "\(working)", "\(s.agents.count) terminals open"),
            ("Output tokens today", "\(f(tokensToday / 1e6, 2))M", "\(requestsToday) requests"),
            ("Downloads", "\(f(100 * dlDone / dlTotal))%", "\(f(gib(dlDone))) of \(f(gib(dlTotal))) GiB"),
            (taskLabel, s.pi.configured ? chip(piState) : "<small class=muted>none</small>", s.pi.configured ? "\(s.pi.commits.count) commits · \(s.pi.changedFiles) uncommitted" : "add task.json"),
            ("Disk free", "\(f(gib(s.diskFreeBytes) / 1024, 2))<small class=muted> TiB</small>", "SSD cache \(f(s.cache?.usedGiB ?? 0)) GiB"),
        ]
        let kpiHTML = kpis.map { "<div class=kpi><div class=k>\($0.0)</div><div class=v>\($0.1)</div><div class=s>\(esc($0.2))</div></div>" }.joined()

        let tokItems = s.usage.map { (name($0.modelId), ($0.completionTokens ?? 0) / 1000) }.sorted { $0.1 > $1.1 }.prefix(5)
        let spdItems = s.usage.filter { ($0.requests ?? 0) > 0 }.map { (name($0.modelId), $0.generationTps ?? 0) }.sorted { $0.1 > $1.1 }.prefix(5)
        let charts = "<div class=cap>Output tokens today (thousands)</div>" + barChart(Array(tokItems), unit: "K tokens") { "\(f($0))K" }
            + "<div class=cap style='margin-top:6px'>Average generation speed today (tok/s)</div>" + barChart(Array(spdItems), unit: "tok/s") { f($0) }
        let trends = sparkline(s.history.map { ($0.t, $0.memoryGiB) }, label: "Model memory", unit: "GiB") { f($0) }
            + sparkline(s.history.map { ($0.t, Double($0.active)) }, label: "Requests in flight", unit: "") { f($0) }

        var dl = ""
        for d in s.downloads {
            var meta = "\(f(gib(d.size), 1)) / \(f(gib(d.total), 1)) GiB"
            if let sp = d.speed { meta += " · \(f(sp / 1e6)) MB/s" }
            if let eta = d.eta { meta += " · ~\(f(eta / 60)) min left" }
            dl += "<div class=dlrow><div class=dlhead><span title='\(esc(d.repo))'>\(esc(d.label))</span>\(chip(d.state))</div>"
                + "<div class=bar title='\(f(d.percent, 1))%'><div style='width:\(f(d.percent, 1))%'></div></div><div class=cap>\(f(d.percent))% · \(meta)</div></div>"
        }
        if dl.isEmpty { dl = "<p class=muted>No downloads tracked.</p>" }
        var pi = "<div class=dlhead><span>\(esc(s.pi.agent ?? "agent")) · \(s.pi.steps) steps · last \(ago(s.pi.lastActivity, now: now))</span>\(chip(piState))</div>"
            + "<div class=cap>\(s.pi.commits.count) commits · \(s.pi.changedFiles) uncommitted\(s.pi.files.isEmpty ? "" : " · files: " + esc(s.pi.files.joined(separator: ", ")))</div>"
        if !s.pi.commits.isEmpty { pi += "<ul>" + s.pi.commits.prefix(3).map { "<li><code>\(esc($0))</code></li>" }.joined() + "</ul>" }
        if !s.pi.recentStep.isEmpty { pi += "<div class='cap clip'>now: <code>\(esc(s.pi.recentStep))</code></div>" }
        if !s.pi.configured { pi = "<p class=muted>No task tracked. Add <code>task.json</code> to the data folder.</p>" }

        let sizes = Array(Set(s.recall.filter { r in roster.members.contains { $0.modelID == r.model } }.map(\.target)).union([480_000])).sorted()
        var rec = "<table><tr><th></th>" + sizes.map { "<th>\($0 / 1000)K</th>" }.joined() + "</tr>"
        for m in roster.members {
            rec += "<tr><td class=name>\(esc(m.label))\(unseated.contains(m.key) ? " (unseated)" : "")</td>"
            for size in sizes {
                if let r = s.recall.first(where: { $0.model == m.modelID && $0.target == size }) {
                    rec += "<td title='\(esc(m.label)) at \(size) tokens: \(r.correct ? "recalled" : "missed") in \(f(r.seconds))s' style='color:\(r.correct ? "var(--goodtext)" : "var(--crit)")'>\(r.correct ? "✓" : "✕") <span class=muted>\(f(r.seconds / 60, 1))m</span></td>"
                } else if m.key == "glm" && size == 480_000 {
                    rec += "<td title='Served, but the reply was garbage' style='color:var(--crit)'>✕ garbage</td>"
                } else { rec += "<td class=muted>—</td>" }
            }
            rec += "</tr>"
        }
        rec += "</table>"
        let shortArea = ["Tool calls": "Tools", "Review accuracy": "Review", "Writing accuracy": "Writing"]
        var rat = "<table><tr><th></th>" + s.ratingAreas.map { "<th>\(esc(shortArea[$0] ?? $0))</th>" }.joined() + "<th>Gates</th></tr>"
        for r in s.ratings {
            let n = r.name.replacingOccurrences(of: "-27B", with: "").replacingOccurrences(of: "-5.3-Flash", with: "")
            rat += "<tr><td class=name>\(esc(n))</td>" + r.values.map(heatCell).joined() + "<td class=muted title='\(esc(r.gates))'>\(esc(r.gates.components(separatedBy: " (").first ?? ""))</td></tr>"
        }
        rat += "</table>"

        func daemonRunsPanel(_ s: DashboardSnapshot) -> String {
            guard !s.daemonRuns.isEmpty else { return "<div class=muted>no runs recorded</div>" }
            let time: (Date) -> String = { d in
                guard d.timeIntervalSince1970 > 0 else { return "—" }
                let f = DateFormatter(); f.dateFormat = "MM-dd HH:mm"; f.timeZone = .current
                return f.string(from: d)
            }
            return "<ul>" + s.daemonRuns.reversed().prefix(8).map { r in
                "<li title='\(esc(r.job)) · slot \(esc(time(r.slot ?? Date(timeIntervalSince1970: 0))))'>\(chip(r.outcome)) <span class=cap>\(esc(r.job))</span> <span class=muted>\(esc(time(r.at)))</span></li>"
            }.joined() + "</ul>"
        }
        func list(_ title: String, _ items: [String], _ n: Int) -> String {
            items.isEmpty ? "" : "<h3>\(title)</h3><ul>" + items.prefix(n).map { "<li title='\(esc($0))'>\(esc($0))</li>" }.joined() + "</ul>"
        }
        let notes = list("Now", s.notes.now, 4) + list("Next", s.notes.next, 5) + list("Done today", s.notes.done, 4)
        // The throughput card is a fourth track only when it exists: an empty
        // history leaves the page's original three-track first row, never a hole.
        let trend = dashboardUsageTrendCard(s.usageTrend)
        let party = dashboardPartyCard(s.party)
        // A class, never an inline style: an inline grid-template-columns beats
        // the @media (max-width:900px) stacking rule below it whatever the
        // selector, so the row would stop stacking on a narrow window exactly
        // when the extra cards exist. The stylesheet carries .r4 and .r5, and
        // the media rule names both at the same two-class specificity.
        let r1 = dashboardRowTracks(cards: 3 + (trend.isEmpty ? 0 : 1) + (party.isEmpty ? 0 : 1))
        var gh = "<h3>Open PRs</h3>" + (s.github.prs.isEmpty ? "<div class=muted>none</div>"
            : "<ul>" + s.github.prs.prefix(4).map { "<li>#\($0.number) \(esc($0.title))\($0.isDraft == true ? " · draft" : "")</li>" }.joined() + "</ul>")
        gh += "<h3>CI</h3>" + s.github.runs.prefix(2).map { r in
            let st = r.conclusion == "success" ? "done" : (r.conclusion == "failure" ? "failed" : "working")
            return "<div class=clip>\(chip(st)) <span class=cap>\(esc(String((r.displayTitle ?? "").prefix(44))))</span></div>"
        }.joined()
        gh += "<div class=cap style='margin-top:6px'>\(s.github.openIssues) open issues · checked \(ago(s.github.checkedAt > 0 ? Date(timeIntervalSince1970: s.github.checkedAt) : nil, now: now))</div>"

        let stamp = DateFormatter(); stamp.dateFormat = "HH:mm:ss"
        return """
        <!doctype html><html lang=en><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>
        <meta http-equiv=refresh content=60><title>\(esc(tabTitle(s, health: health(s))))</title><link rel=icon type='image/svg+xml' href=\"\(favicon(health: health(s)))\"><style>\(css)</style></head><body>
        <header><h1>Local AI · \(esc(Host.current().localizedName ?? "this Mac"))</h1><span class=muted>updated \(stamp.string(from: now)) · refreshes every minute · hover anything for detail · <code>tob dashboard</code></span></header>
        <section class=kpis>\(kpiHTML)</section>
        <section class='row r1\(r1)'>
         <div class=card><h2>Team and server <span>live</span></h2>\(nodeDiagram(s, roster: roster))</div>
         <div class=card><h2>oMLX today <span>by model</span></h2>\(charts)<div style='margin-top:auto'>\(trends)</div></div>
         \(trend)\(party)
         <div class=card><h2>Model downloads</h2>\(dl)<h2 style='margin-top:6px'>\(esc(s.pi.configured ? s.pi.title : "Agent task")) <span>\(esc(s.pi.issue ?? ""))</span></h2>\(pi)</div>
        </section>
        <section class='row r2'>
         <div class=card><h2>Context recall <span>needle at 40% depth · minutes to answer</span></h2>\(rec)<h2 style='margin-top:10px'>Ratings <span>scorecard %, darker = higher</span></h2>\(rat)</div>
         <div class='card list'><h2>Now and next</h2>\(notes)</div>
         \(s.daemonRuns.isEmpty ? "" : "<div class='card list'><h2>Daemon runs <span>the daily jobs, newest first</span></h2>\(daemonRunsPanel(s))</div>")
         <div class='card list'><h2>GitHub · 0xLeif/tob</h2>\(gh)</div>
        </section></body></html>
        """
    }

    static let css = #"""
    :root{color-scheme:light;--page:#f9f9f7;--surface:#fcfcfb;--ink:#0b0b0b;--ink2:#52514e;--muted:#898781;--axis:#c3c2b7;--ring:rgba(11,11,11,.10);--s1:#2a78d6;--s1soft:rgba(42,120,214,.14);--goodtext:#006300;--warn:#b07a00;--crit:#d03b3b;--track:#e8e7e1}
    @media (prefers-color-scheme:dark){:root:where(:not([data-theme="light"])){color-scheme:dark;--page:#0d0d0d;--surface:#1a1a19;--ink:#f0efec;--ink2:#c3c2b7;--muted:#898781;--axis:#383835;--ring:rgba(255,255,255,.10);--s1:#3987e5;--s1soft:rgba(57,135,229,.18);--goodtext:#0ca30c;--warn:#fab219;--crit:#e66767;--track:#2c2c2a}}
    :root[data-theme="dark"]{color-scheme:dark;--page:#0d0d0d;--surface:#1a1a19;--ink:#f0efec;--ink2:#c3c2b7;--muted:#898781;--axis:#383835;--ring:rgba(255,255,255,.10);--s1:#3987e5;--s1soft:rgba(57,135,229,.18);--goodtext:#0ca30c;--warn:#fab219;--crit:#e66767;--track:#2c2c2a}
    *{box-sizing:border-box}html,body{height:100%}
    body{margin:0;background:var(--page);color:var(--ink);font:12.5px/1.35 -apple-system,BlinkMacSystemFont,"SF Pro Text","Segoe UI",sans-serif;display:grid;grid-template-rows:auto auto 1fr .82fr;gap:10px;padding:12px 16px;height:100vh;overflow:hidden}
    header{display:flex;justify-content:space-between;align-items:baseline;gap:12px}h1{font-size:16px;margin:0;font-weight:650}
    .muted{color:var(--muted)}i{font-style:normal}code{font:11px ui-monospace,SFMono-Regular,Menlo,monospace;color:var(--ink2)}.cap{color:var(--muted);font-size:11px}.clip{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    .kpis{display:grid;grid-template-columns:repeat(8,1fr);gap:10px}.kpi{background:var(--surface);border:1px solid var(--ring);border-radius:10px;padding:8px 12px;min-width:0}
    .kpi .k{color:var(--ink2);font-size:11.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.kpi .v{font-size:22px;font-weight:650;letter-spacing:-.01em;white-space:nowrap}.kpi .s{color:var(--muted);font-size:11px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    .row{display:grid;gap:10px;min-height:0}.r1{grid-template-columns:1.45fr 1fr 1fr}.r4{grid-template-columns:1.3fr .95fr .8fr .95fr}.r5{grid-template-columns:1.25fr .9fr .75fr .85fr .95fr}.r2{grid-template-columns:1.1fr 1.25fr .95fr}
    .card{background:var(--surface);border:1px solid var(--ring);border-radius:10px;padding:10px 12px;min-height:0;overflow:hidden;display:flex;flex-direction:column}
    .card h2{font-size:12.5px;margin:0 0 6px;font-weight:650;display:flex;justify-content:space-between;gap:8px}.card h2 span{font-weight:400;color:var(--muted)}
    .chart{width:100%;height:auto;display:block}.nodes{flex:1;min-height:0;height:100%}
    .lab{font-size:12px;fill:var(--ink2)}.val{font-size:12px;fill:var(--ink);font-weight:600}.s1{fill:var(--s1)}.track{fill:var(--track)}
    .base{stroke:var(--axis);stroke-width:1}.line{fill:none;stroke:var(--s1);stroke-width:2;stroke-linejoin:round}.area{fill:var(--s1soft)}.dot{fill:var(--s1);stroke:var(--surface);stroke-width:2}.hit{fill:transparent}.hit:hover{fill:var(--s1soft)}
    .node rect{fill:var(--surface);stroke:var(--axis);stroke-width:1.2}.node.model.on rect,.node.server rect{stroke:var(--s1);stroke-width:1.6}.node.server.down rect{stroke:var(--crit)}
    .node.off rect,.node.model.off rect{stroke-dasharray:4 3}.node.you rect{fill:var(--s1soft);stroke:var(--s1)}
    .nt{font-size:12px;font-weight:650;fill:var(--ink)}.ns{font-size:10.5px;fill:var(--muted)}.at{font-size:10px;fill:var(--ink)}
    .edge{fill:none;stroke:var(--axis);stroke-width:1.4}.edge.dashed{stroke-dasharray:4 3}.arrowhead{fill:var(--axis)}
    .agent rect{fill:var(--s1soft);stroke:var(--s1);stroke-width:1}.agent.idle rect{fill:none;stroke:var(--axis)}.node.dl rect:first-child{stroke-dasharray:4 3}
    .chip{display:inline-block;padding:0 7px;border-radius:999px;font-size:11px;font-weight:600;border:1px solid var(--ring);white-space:nowrap}
    .chip.good{color:var(--goodtext)}.chip.warn{color:var(--warn)}.chip.crit{color:var(--crit)}.chip.muted{color:var(--muted)}
    .dlrow{margin:2px 0 7px}.dlhead{display:flex;justify-content:space-between;gap:6px;font-size:12px}.bar{height:7px;background:var(--track);border-radius:4px;overflow:hidden;margin:3px 0 2px}.bar>div{height:100%;background:var(--s1);border-radius:4px}
    ul{margin:2px 0 4px;padding-left:16px}li{margin:1px 0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    .list h3{font-size:10.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);margin:6px 0 2px}
    table{border-collapse:separate;border-spacing:2px;width:100%;font-size:11.5px}th{color:var(--muted);font-weight:600;text-align:left;padding:2px 4px;white-space:nowrap}td{padding:3px 5px;border-radius:4px;white-space:nowrap}td.name{color:var(--ink2)}
    .bars{margin:2px 0 4px}.brow{display:grid;grid-template-columns:88px 1fr 46px;align-items:center;gap:6px;font-size:12px;margin:3px 0}.bl{color:var(--ink2);text-align:right;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.bt{display:block}.bf{display:block;height:10px;background:var(--s1);border-radius:3px}.bv{font-weight:600;font-variant-numeric:tabular-nums}.spk{width:100%;height:44px;display:block}
    .spark{margin-bottom:6px}.sparkhead{display:flex;justify-content:space-between;font-size:11.5px;color:var(--ink2)}.sparkhead b{color:var(--ink)}
    @media (max-width:900px){body{height:auto;overflow:auto;grid-template-rows:none}.kpis{grid-template-columns:repeat(2,1fr)}.r1,.r2,.r1.r4,.r1.r5{grid-template-columns:1fr}}
    """#
}
