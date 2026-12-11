import XCTest
@testable import TobKit

final class DashboardTests: XCTestCase {
    /// REQ-dashboard-1 AC2: the team-constant test is now a default-constant
    /// test — the shipped default equals the served team, with no retired
    /// member — and the dashboard rows map from the roster, not a constant.
    func testShippedDefaultEqualsTheServedTeam() {
        XCTAssertEqual(
            TeamRoster.defaultTeam.map(\.modelID),
            ["GLM-5.3-Flash-oQ4e-mtp", "Qwen4-35B-A3B-oQ6e-mtp", "Ternary-Bonsai-2.5-27B-mlx-2bit"]
        )
        XCTAssertEqual(TeamRoster.defaultTeam.map(\.key), ["glm", "qwen", "bonsai"])
        XCTAssertFalse(TeamRoster.defaultTeam.map(\.modelID).contains { $0.lowercased().contains("flint") || $0.contains("Qwen3.8") || $0.lowercased().contains("inkling") || $0.lowercased().contains("deepseek") })
        let members = dashboardTeamMembers(from: TeamRoster.shippedDefault)
        XCTAssertEqual(members.map(\.modelID), TeamRoster.defaultTeam.map(\.modelID))
        XCTAssertEqual(members.map(\.key), ["glm", "qwen", "bonsai"])
        XCTAssertEqual(members.first?.seat, "orchestrator · 2nd review")
    }

    /// REQ-dashboard-1 AC1: the render is pinned against a fixture roster
    /// file (not the constant) — the page follows the file's members, and a
    /// member the server does not serve is marked "(unseated)", never dropped.
    func testRenderFollowsAFixtureRosterAndMarksUnseated() {
        let fixture = TeamRoster(
            members: [
                TeamMember(key: "atlas", label: "Atlas-70B", modelID: "Atlas-70B-oQ4e", seat: "worker · fixture", template: "atlas-worker", role: "worker"),
                TeamMember(key: "hera", label: "Hera-9B", modelID: "Hera-9B-oQ8e", seat: "checker · fixture", template: "hera-checker", role: "checker"),
            ],
            retired: "fixture retired line"
        )
        var snapshot = DashboardSnapshot()
        // The server serves only the first fixture member.
        snapshot.servedModels = ["Atlas-70B-oQ4e"]
        let html = DashboardRenderer.html(snapshot, roster: fixture)
        XCTAssertTrue(html.contains("Atlas-70B"), "the fixture member renders")
        XCTAssertTrue(html.contains("worker · fixture"), "the fixture seat line renders")
        XCTAssertTrue(html.contains("Hera-9B"), "the unserved member renders, never dropped")
        XCTAssertTrue(html.contains("(unseated)"), "the unserved member is marked (unseated)")
        XCTAssertFalse(html.contains("GLM-5.3-Flash-oQ4e-mtp"), "the render follows the file, not the shipped constant")
        // With the served list unknown (empty), nothing is marked — the
        // render never guesses the server's state.
        let unknown = DashboardRenderer.html(DashboardSnapshot(), roster: fixture)
        XCTAssertFalse(unknown.contains("(unseated)"))
    }

    func testModelKeyFromAgentName() {
        func agent(_ name: String, _ kind: String = "pi") -> DashboardAgent {
            DashboardAgent(address: "t1", name: name, agent: kind, state: "working", cwd: "~")
        }
        XCTAssertEqual(dashboardModelKey(for: agent("orch-starling-55")), "glm")
        XCTAssertEqual(dashboardModelKey(for: agent("rs1-glm53")), "glm")
        XCTAssertEqual(dashboardModelKey(for: agent("chk2-starling-55")), "qwen")
        XCTAssertEqual(dashboardModelKey(for: agent("rv55-qwen38")), "qwen")
        XCTAssertEqual(dashboardModelKey(for: agent("w-pi-bonsai")), "bonsai")
        XCTAssertEqual(dashboardModelKey(for: agent("ternary-worker")), "bonsai")
        XCTAssertEqual(dashboardModelKey(for: agent("w-pi-tob")), "qwen", "an unmatched pi name degrades to the general seat, never a retired key")
        XCTAssertNil(dashboardModelKey(for: agent("dashboard", "sh")))
    }

    func testDownloadRateAndETA() {
        let prev = DashboardState.ByteSample(bytes: 1_000, t: 100)
        let r = dashboardDownloadRate(size: 3_000, total: 10_000, previous: prev, now: 110)
        XCTAssertEqual(r.speed, 200)
        XCTAssertEqual(r.eta, 35)
        XCTAssertNil(dashboardDownloadRate(size: 3_000, total: 10_000, previous: nil, now: 110).speed)
        XCTAssertNil(dashboardDownloadRate(size: 500, total: 10_000, previous: prev, now: 110).speed, "a shrinking folder gives no speed")
    }

    func testDownloadStatusReadsOnlyTheLastRun() {
        let restarted = """
        START 12:34:48
        Terminated: 15  hf download Jundot/X
        FAILED 13:43:02
        START 13:43:10
        """
        XCTAssertEqual(dashboardDownloadStatus(log: restarted, dir: "X", repo: "Jundot/X", running: "8891 hf download Jundot/X"), "downloading")
        XCTAssertEqual(dashboardDownloadStatus(log: restarted, dir: "X", repo: "Jundot/X", running: ""), "stopped")
        XCTAssertEqual(dashboardDownloadStatus(log: restarted + "\nFAILED 14:00:00", dir: "X", repo: "Jundot/X", running: ""), "failed")
        XCTAssertEqual(dashboardDownloadStatus(log: restarted + "\nDONE_X 15:00:00", dir: "X", repo: "Jundot/X", running: ""), "done")
        XCTAssertEqual(dashboardDownloadStatus(log: "no markers", dir: "X", repo: "Jundot/X", running: "Jundot/X"), "downloading")
    }

    func testRateWindowKeepsFifteenMinutesAndUsesTheOldestAsBaseline() {
        let now = 10_000.0
        let samples = [1_000.0, 800, 400, 60].map { DashboardState.ByteSample(bytes: now - $0, t: now - $0) }
        let w = dashboardRateWindow(samples, now: now)
        XCTAssertEqual(w.kept.map(\.t), [now - 800, now - 400, now - 60])
        XCTAssertEqual(w.baseline?.t, now - 800)
        // Bursty growth averages out: 4.8 GB landing over 800 s is 6 MB/s, not 0 or 80 MB/s.
        let burst = [DashboardState.ByteSample(bytes: 0, t: now - 800), DashboardState.ByteSample(bytes: 0, t: now - 60)]
        let rate = dashboardDownloadRate(size: 4.8e9, total: 9.6e9, previous: dashboardRateWindow(burst, now: now).baseline, now: now)
        XCTAssertEqual(rate.speed, 6e6)
        XCTAssertEqual(rate.eta, 800)
    }

    func testTaskConfigLoadsAndExpandsHome() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("tob-task-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("task.json")
        try Data(##"{"title":"Pi commands","issue":"#25","clone":"~/Dev/clone","base":"main","agent":"w-pi"}"##.utf8).write(to: url)
        let task = try XCTUnwrap(DashboardTask.load(from: url, home: "/home/someone"))
        XCTAssertEqual(task.clone, "/home/someone/Dev/clone")
        XCTAssertEqual(task.agent, "w-pi")
        XCTAssertNil(task.files)
        XCTAssertNil(DashboardTask.load(from: dir.appendingPathComponent("missing.json"), home: "/h"))
        XCTAssertEqual(dashboardPiSessionFolder(forCwd: "/home/someone/Dev/clone"), "--home-someone-Dev-clone--")
    }

    func testPageWithoutATaskSaysHowToAddOne() {
        let html = DashboardRenderer.html(DashboardSnapshot())
        XCTAssertTrue(html.contains("Add <code>task.json</code>"))
        XCTAssertFalse(html.contains("#25") || html.contains("w-pi-tob"), "nothing from one day's task is hard-coded")
    }

    func testDownloadPercentIsCappedAndDoneIsFull() {
        XCTAssertEqual(DashboardDownload(label: "x", repo: "r", size: 50, total: 200, speed: nil, eta: nil, state: "downloading").percent, 25)
        XCTAssertEqual(DashboardDownload(label: "x", repo: "r", size: 300, total: 200, speed: nil, eta: nil, state: "downloading").percent, 100)
        XCTAssertEqual(DashboardDownload(label: "x", repo: "r", size: 10, total: 200, speed: nil, eta: nil, state: "done").percent, 100)
    }

    func testHistoryKeepsThreeHoursAndAtMost180Points() {
        let now = 100_000.0
        let old = DashboardHistoryPoint(t: now - 4 * 3600, memoryGiB: 1, active: 0)
        let recent = (0..<200).map { DashboardHistoryPoint(t: now - Double($0) * 10, memoryGiB: 2, active: 1) }
        let trimmed = dashboardTrimHistory([old] + recent.reversed(), now: now)
        XCTAssertEqual(trimmed.count, 180)
        XCTAssertFalse(trimmed.contains(old))
        XCTAssertEqual(trimmed.last?.t, now)
    }

    func testParseScorecardKeepsTeamModelsOnly() {
        let text = """
        | Model | Runs | Tool calls | Chough | Gates & safety |
        |---|---|---|---|---|
        | Flint | 9 | 98% → (90% conf, n=9) | 35% ↑ (70% conf, n=2) | clean (worst 95%, n=7) |
        | Gemma-4-31B | 3 | 91% ↓ (80% conf, n=3) | 0% (80% conf, n=1) | clean |
        | Ternary-Bonsai-2.5-27B | 5 | 85% ↑ (70% conf, n=5) | — | clean |
        | GLM-5.3-Flash | 8 | 99% → (90% conf, n=8) | — | **1 violation** (worst 0%, n=7) |

        ## How each area is scored
        """
        let rows = dashboardParseScorecard(text, areas: ["Tool calls", "Chough", "Swift"])
        XCTAssertEqual(rows.map(\.name), ["Ternary-Bonsai-2.5-27B", "GLM-5.3-Flash"], "retired (Flint) and non-team (Gemma) rows are dropped")
        XCTAssertEqual(rows[0].values, [85, nil, nil])
        XCTAssertEqual(rows[1].values, [99, nil, nil])
        XCTAssertEqual(rows[1].gates, "1 violation (worst 0%, n=7)")
        // The filter derives from the roster's tokens: a fixture roster keeps
        // only its own members' rows.
        let fixtureRows = dashboardParseScorecard(text, areas: ["Tool calls"], teamNames: ["GLM-5.3-Flash", "GLM"])
        XCTAssertEqual(fixtureRows.map(\.name), ["GLM-5.3-Flash"], "the fixture roster's tokens decide the filter")
    }

    func testParseRecallKeepsFirstUncachedRun() {
        let text = """
        {"model": "Ternary-Bonsai-2.5-27B-mlx-2bit", "target": 200000, "correct": true, "seconds": 169.8}
        {"model": "Ternary-Bonsai-2.5-27B-mlx-2bit", "target": 200000, "correct": true, "seconds": 6.0}
        {"model": "GLM-5.3-Flash-oQ4e-mtp", "target": 128000, "correct": false, "seconds": 98.1}
        not json
        """
        let r = dashboardParseRecall(text)
        XCTAssertEqual(r.count, 2)
        XCTAssertEqual(r[0], DashboardRecall(model: "Ternary-Bonsai-2.5-27B-mlx-2bit", target: 200000, correct: true, seconds: 169.8))
        XCTAssertFalse(r[1].correct)
    }

    func testRendererPiecesNeverRelyOnColorAlone() {
        XCTAssertTrue(DashboardRenderer.chip("failed").contains("✕ failed"))
        XCTAssertTrue(DashboardRenderer.chip("error").contains("✕ error"), "a daemon error run is crit, not muted (corvid-agent, PR #121)")
        XCTAssertTrue(DashboardRenderer.chip("interrupted").contains("▲ interrupted"))
        XCTAssertTrue(DashboardRenderer.chip("working").contains("● working"))
        XCTAssertTrue(DashboardRenderer.heatCell(84).contains(">84<"))
        XCTAssertEqual(DashboardRenderer.heatCell(nil), "<td class=muted>—</td>")
        let bars = DashboardRenderer.barChart([("Bonsai", 50), ("GLM", 100)], unit: "tok/s") { "\(Int($0))" }
        XCTAssertTrue(bars.contains("width:50.0%") && bars.contains("width:100.0%") && bars.contains(">100<"))
        XCTAssertTrue(DashboardRenderer.sparkline([(1, 2)], label: "Memory", unit: "GiB") { "\($0)" }.contains("Collecting"))
    }

    /// Leif (2026-12-10 evening): the node diagram hard-coded "Claude ·
    /// coordinator", but GLM orchestrates (team table 2026-12-06/07) and no
    /// Herdr template runs Claude. The coordinator node renders the roster's
    /// orchestrator member — a shipped-default roster means GLM-5.3-Flash.
    func testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode() {
        // Hermetic: the SHIPPED default roster, never the machine's team.toml
        // (corvid-agent, PR #122 round 4). Scoped to the coord group so the
        // member-row loop's own GLM box can't make the positive assertions
        // vacuous.
        let html = DashboardRenderer.nodeDiagram(DashboardSnapshot(), roster: .shippedDefault)
        let coord = html.components(separatedBy: "<g class='node coord'>").dropFirst().first?
            .components(separatedBy: "</g>").first ?? ""
        XCTAssertTrue(coord.contains(">GLM-5.3-Flash</text>"), "coord node is the roster's orchestrator: \(coord)")
        XCTAssertTrue(coord.contains(">orchestrator</text>"), "coord subtitle is the role, not a doubled seat line: \(coord)")
        // The seat line lives in the member row and the tooltip, not the
        // coord box's visible text.
        XCTAssertFalse(coord.contains(">orchestrator · 2nd review</text>"), "the coord box's visible text is the role, not the seat line: \(coord)")
        XCTAssertFalse(html.contains(">Claude<"), "Claude is never hard-coded as the coordinator")
    }

    /// q-9 (week plan): the dashboard renders the daemon's bounded run history
    /// as its own panel — job, outcome chip (icon + label), real finish time —
    /// so a blank morning like the 2026-12-10 spawn-failed slots is visible at
    /// a glance.
    func testDaemonRunsPanelRendersJobOutcomeAndRealTime() {
        var s = DashboardSnapshot()
        let fmt = ISO8601DateFormatter()
        let t = fmt.date(from: "2026-12-10T14:30:27Z")!
        s.daemonRuns = [
            DashboardDaemonRun(job: "morning-hygiene", outcome: "error", at: t, slot: t),
            DashboardDaemonRun(job: "morning-facts", outcome: "done", at: t.addingTimeInterval(1800), slot: t.addingTimeInterval(1800)),
        ]
        let html = DashboardRenderer.html(s)
        XCTAssertTrue(html.contains("Daemon runs"), "the panel has a title: \(html.contains("Daemon runs"))")
        XCTAssertTrue(html.contains("morning-hygiene"), "each run names its job")
        XCTAssertTrue(html.contains("✕ error"), "an error run is a crit chip with an icon, never a muted circle (corvid-agent, PR #121)")
        XCTAssertTrue(html.contains("morning-facts") && html.contains("morning-hygiene"))
        if let newer = html.range(of: "morning-facts"), let older = html.range(of: "morning-hygiene") {
            XCTAssertLessThan(newer.lowerBound, older.lowerBound, "the card reads newest first")
        }
        let local = { (d: Date) -> String in
            let f = DateFormatter(); f.dateFormat = "MM-dd HH:mm"; f.timeZone = .current
            return f.string(from: d)
        }
        XCTAssertTrue(html.contains(local(t)), "the real finish time renders in local time (\(local(t)))")
    }

    func testDaemonRunsPanelIsEmptyWithoutRunsAndEscapesJobNames() {
        let bare = DashboardRenderer.html(DashboardSnapshot())
        XCTAssertFalse(bare.contains("Daemon runs"), "no panel when the daemon has no history")
        var s = DashboardSnapshot()
        s.daemonRuns = [DashboardDaemonRun(job: "<script>alert(1)</script>", outcome: "done", at: Date(), slot: Date())]
        let html = DashboardRenderer.html(s)
        XCTAssertFalse(html.contains("<script>"), "job names are HTML-escaped: \(html.suffix(400))")
        XCTAssertTrue(html.contains("&lt;script&gt;"), "escaped job text is present")
    }

    func testDaemonRunsCollectorReadsTheStateFileLeniently() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-daemon-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        // A state file in the #120 shape (history array present).
        let stateJSON = """
        {"lastRuns":{},"lastOutcomes":{},"running":{},"history":[
          {"at":"2026-12-10T14:30:27Z","outcome":"error","slot":"2026-12-10T14:30:00Z","job":"morning-hygiene"},
          {"at":"2026-12-10T15:00:11Z","outcome":"done","slot":"2026-12-10T15:00:00Z","job":"morning-facts"}]}
        """
        try stateJSON.write(to: dir.appendingPathComponent("daemon-state.json"), atomically: true, encoding: .utf8)
        let runs = DashboardCollector.daemonRuns(stateDirectory: dir)
        XCTAssertEqual(runs.count, 2)
        XCTAssertEqual(runs.first?.job, "morning-hygiene")
        XCTAssertEqual(runs.first?.outcome, "error")
        // Pre-history state file (no history key) loads as no runs, never corrupt.
        try #"{"lastRuns":{},"lastOutcomes":{},"running":{}}"#.write(to: dir.appendingPathComponent("daemon-state.json"), atomically: true, encoding: .utf8)
        let none = DashboardCollector.daemonRuns(stateDirectory: dir)
        XCTAssertTrue(none.isEmpty)
        // A missing state file entirely is also no runs, never an error
        // (corvid-agent, PR #121).
        let missing = DashboardCollector.daemonRuns(
            stateDirectory: dir.appendingPathComponent("does-not-exist", isDirectory: true))
        XCTAssertTrue(missing.isEmpty)
    }

    func testFullPageRendersFromAnEmptySnapshot() {
        let html = DashboardRenderer.html(DashboardSnapshot())
        XCTAssertTrue(html.hasPrefix("<!doctype html>"))
        XCTAssertTrue(html.contains("http-equiv=refresh content=60"))
        XCTAssertTrue(html.contains("✕ down"), "a missing server shows as down, with an icon")
        XCTAssertFalse(html.contains("nan") || html.contains("inf%"))
    }
}
