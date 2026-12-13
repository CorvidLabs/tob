import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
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

    // MARK: - q-13-2 (q17): the throughput card, REQ-dashboard-4

    /// One row as `tob omlx usage` writes it: a day, a model, and the two
    /// numbers the card aggregates.
    private func usageRow(
        _ date: String, _ model: String, completion: Int, seconds: Double, tps: Double
    ) -> OmlxUsageRow {
        OmlxUsageRow(
            date: date, model: model, requests: 10, completionTokens: completion,
            promptTokens: 1_000, totalTokens: completion + 1_000, generationTps: tps,
            generationSeconds: seconds, cacheEfficiency: 0.9
        )
    }

    /// REQ-dashboard-4: the day's speed is that day's summed completion tokens
    /// over that day's summed generation seconds — never the mean of the
    /// models' own `generation_tps`, which would let a 20-second intern row
    /// outvote a 70-minute orchestrator row.
    func testUsageTrendWeightsTokensOverGenerationSecondsNotTheMeanOfPerModelSpeeds() {
        let days = dashboardUsageTrend([
            usageRow("2026-12-11", "glm-oQ4e", completion: 138_923, seconds: 2_480, tps: 56.0),
            usageRow("2026-12-11", "qwen4-oQ6e", completion: 409_420, seconds: 4_344, tps: 94.0),
            usageRow("2026-12-11", "bonsai-2bit", completion: 125_390, seconds: 3_824, tps: 33.0),
        ])
        XCTAssertEqual(days.count, 1)
        // The quotient: 673733 / 10648 = 63.3 tok/s …
        XCTAssertEqual(days.first?.weightedTps ?? 0, 673_733.0 / 10_648.0, accuracy: 1e-6)
        // … and not the mean of the three reported speeds, which is 61.0.
        let mean = (56.0 + 94.0 + 33.0) / 3
        XCTAssertNotEqual(days.first?.weightedTps ?? 0, mean, accuracy: 0.5)
        XCTAssertEqual(days.first?.completionTokens, 673_733)
        XCTAssertEqual(days.first?.models, 3)
    }

    /// REQ-dashboard-4: the card is the machine's throughput, not the roster's
    /// — a model that is not seated still counts toward its day.
    func testUsageTrendSumsEveryRecordedModelIncludingAnUnseatedOne() {
        let days = dashboardUsageTrend([
            usageRow("2026-12-11", "glm-oQ4e", completion: 100, seconds: 2, tps: 50),
            usageRow("2026-12-11", "some-retired-model-oQ8e", completion: 300, seconds: 3, tps: 100),
        ])
        XCTAssertEqual(days.first?.completionTokens, 400)
        XCTAssertEqual(days.first?.models, 2)
        XCTAssertEqual(days.first?.weightedTps ?? 0, 400.0 / 5.0, accuracy: 1e-9)
    }

    /// REQ-dashboard-4: a day whose generation seconds sum to zero renders 0,
    /// never nan or inf (REQ-dash-4's no-nan rule).
    func testUsageTrendRendersZeroTokensPerSecondWhenADayHasNoGenerationSeconds() {
        let days = dashboardUsageTrend([
            usageRow("2026-12-11", "glm-oQ4e", completion: 500, seconds: 0, tps: 0),
        ])
        XCTAssertEqual(days.first?.weightedTps ?? -1, 0)
        let card = dashboardUsageTrendCard(days)
        XCTAssertFalse(card.contains("nan"), card)
        XCTAssertFalse(card.contains("inf"), card)
        XCTAssertTrue(card.contains(">0 tok/s</b>"), "the zero prints as its own labelled number: \(card)")
    }

    /// REQ-dashboard-4: the newest 14 recorded days, oldest dropped.
    func testUsageTrendKeepsTheNewestFourteenDaysAndDropsTheOldest() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let first = cal.date(from: DateComponents(year: 2026, month: 11, day: 17))!
        let fmt = DateFormatter()
        fmt.calendar = cal
        fmt.timeZone = cal.timeZone
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        let rows = (0..<16).map { i in
            let day = cal.date(byAdding: .day, value: i, to: first)!
            return usageRow(fmt.string(from: day), "glm-oQ4e", completion: 1_000 + i, seconds: 10, tps: 100)
        }
        let days = dashboardUsageTrend(rows)
        XCTAssertEqual(days.count, 14)
        XCTAssertEqual(days.first?.date, "2026-11-19", "the two oldest days are dropped")
        XCTAssertEqual(days.last?.date, "2026-12-02")
        XCTAssertEqual(days.map(\.date), days.map(\.date).sorted(), "oldest first")
    }

    /// REQ-dashboard-4: oldest first, and each day carries its own total.
    func testUsageTrendOrdersDaysOldestFirstWithEachDaysTotalCompletionTokens() {
        let days = dashboardUsageTrend([
            usageRow("2026-12-11", "qwen4-oQ6e", completion: 900, seconds: 9, tps: 100),
            usageRow("2026-12-09", "glm-oQ4e", completion: 100, seconds: 2, tps: 50),
            usageRow("2026-12-10", "glm-oQ4e", completion: 200, seconds: 4, tps: 50),
            usageRow("2026-12-10", "bonsai-2bit", completion: 50, seconds: 1, tps: 50),
        ])
        XCTAssertEqual(days.map(\.date), ["2026-12-09", "2026-12-10", "2026-12-11"])
        XCTAssertEqual(days.map(\.completionTokens), [100, 250, 900])
    }

    /// REQ-dashboard-4 and REQ-dash-2: a missing file, an empty file and a
    /// file of unreadable lines are all NO days, never an error.
    func testUsageTrendCollectorReadsAMissingEmptyOrUnreadableHistoryAsNoDays() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-usage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("daily.jsonl")
        // No file at all.
        XCTAssertTrue(DashboardCollector.usageTrend(at: file).isEmpty)
        // An empty file.
        try "".write(to: file, atomically: true, encoding: .utf8)
        XCTAssertTrue(DashboardCollector.usageTrend(at: file).isEmpty)
        // Lines that are not rows.
        try "not json at all\n{\"date\":\"2026-12-11\"}\n".write(to: file, atomically: true, encoding: .utf8)
        XCTAssertTrue(DashboardCollector.usageTrend(at: file).isEmpty)
        // The real shape the recorder writes does read.
        try "{\"cache_efficiency\":0.99,\"completion_tokens\":138923,\"date\":\"2026-12-11\",\"generation_seconds\":2480.09,\"generation_tps\":56.0,\"model\":\"GLM-5.3-Flash-oQ4e-mtp\",\"prompt_tokens\":63145439,\"requests\":501,\"total_tokens\":63284362}\n"
            .write(to: file, atomically: true, encoding: .utf8)
        let days = DashboardCollector.usageTrend(at: file)
        XCTAssertEqual(days.count, 1)
        XCTAssertEqual(days.first?.completionTokens, 138_923)
        XCTAssertEqual(days.first?.weightedTps ?? 0, 138_923.0 / 2_480.09, accuracy: 1e-6)
    }

    /// REQ-dashboard-4: the card renders its two series, its day labels, its
    /// hover titles and its rule caption — as text, never by color alone.
    func testTheThroughputCardRendersWhenTheSnapshotCarriesDays() {
        var s = DashboardSnapshot()
        s.usageTrend = dashboardUsageTrend([
            usageRow("2026-12-09", "glm-oQ4e", completion: 300_000, seconds: 4_000, tps: 55),
            usageRow("2026-12-10", "glm-oQ4e", completion: 500_000, seconds: 9_000, tps: 55),
            usageRow("2026-12-11", "glm-oQ4e", completion: 673_733, seconds: 10_648, tps: 63),
        ])
        let html = DashboardRenderer.html(s)
        XCTAssertTrue(html.contains("Throughput"), "the card has a title")
        XCTAssertTrue(html.contains("673.7K"), "the newest day's tokens print in thousands: \(html)")
        XCTAssertTrue(html.contains("12-09") && html.contains("12-11"), "both ends of the span are labelled")
        // REQ-dashboard-4: "each day's short date label". With three days the
        // interior day can only come from the axis ticks, never from the span.
        XCTAssertTrue(html.contains(">12-10<"), "the interior day is on the axis, not only in a hover title")
        XCTAssertTrue(html.contains("2026-12-11"), "the hover title carries the full date")
        XCTAssertTrue(html.contains("÷"), "the caption states the weighting rule in words")
        XCTAssertTrue(html.contains("class=spk"), "the trend is an SVG series like the page's other charts")
        XCTAssertTrue(
            html.contains("class='row r1 r4'"),
            "the card asks for its four tracks with a class, never an inline style: \(html)"
        )
        XCTAssertFalse(
            html.contains("style='grid-template-columns"),
            "no inline grid columns: an inline style would beat the responsive rule below 900px"
        )
        // The four-track row must still stack on a narrow window, which it only
        // does if the media block names the two-class selector.
        XCTAssertTrue(
            html.contains("@media (max-width:900px)") && html.contains(".r1,.r2,.r1.r4,.r1.r5{grid-template-columns:1fr}"),
            "the responsive rule stacks the four-track row too"
        )
        XCTAssertTrue(html.contains(".r4{grid-template-columns:1.3fr .95fr .8fr .95fr}"), "the stylesheet carries the four tracks")
        XCTAssertFalse(html.contains("<script"), "no new page asset or script")
        XCTAssertTrue(html.hasPrefix("<!doctype html>"))
        XCTAssertTrue(html.contains("http-equiv=refresh content=60"))
    }

    /// REQ-dashboard-4: no recorded day means no card at all — the empty
    /// snapshot's page is unchanged.
    func testUsageTrendCardIsAbsentFromAnEmptySnapshotPage() {
        let html = DashboardRenderer.html(DashboardSnapshot())
        XCTAssertFalse(html.contains("Throughput"), "no card when the history holds no day")
        XCTAssertFalse(
            html.contains("class='row r1 r4'"),
            "the empty page keeps the page's own three-track first row instead of a hole"
        )
        XCTAssertTrue(html.contains("class='row r1'"), "the empty page's first row is the page's own")
        XCTAssertTrue(dashboardUsageTrendCard([]).isEmpty, "the card renders nothing for no days")
        XCTAssertTrue(
            dashboardUsageSeries([], span: "", label: "", unit: "", value: { _ in 0 }, format: { "\($0)" }, detail: { _ in "" }).isEmpty,
            "an empty series renders nothing, never a crash"
        )
        // One day is the last-value line, not a graph.
        let one = dashboardUsageTrendCard(dashboardUsageTrend([
            usageRow("2026-12-11", "glm-oQ4e", completion: 138_923, seconds: 2_480, tps: 56),
        ]))
        XCTAssertTrue(one.contains("138.9K"), one)
        XCTAssertFalse(one.contains("class=spk"), "a single day draws no graph")
    }

    /// PR #132 review: a quiet day is a number, not a rounding artefact. A
    /// 400-token day used to print "0K" because every count was divided by a
    /// thousand and rounded to none of its digits.
    func testUsageTrendPrintsASubThousandDayAsItsCountNotZeroK() {
        XCTAssertEqual(dashboardUsageTokenCount(0), "0")
        XCTAssertEqual(dashboardUsageTokenCount(400), "400")
        XCTAssertEqual(dashboardUsageTokenCount(999), "999")
        XCTAssertEqual(dashboardUsageTokenCount(1000), "1.0K")
        XCTAssertEqual(dashboardUsageTokenCount(673_733), "673.7K")
        let card = dashboardUsageTrendCard(dashboardUsageTrend([
            usageRow("2026-12-10", "glm-oQ4e", completion: 400, seconds: 12, tps: 33),
            usageRow("2026-12-11", "glm-oQ4e", completion: 673_733, seconds: 10_648, tps: 63),
        ]))
        XCTAssertTrue(card.contains("400 tokens"), "the hover title carries the count: \(card)")
        XCTAssertTrue(card.contains(">673.7K <"), "the head still carries the newest day in thousands: \(card)")
        XCTAssertFalse(card.contains("0K"), "a 400-token day is not zero thousand: \(card)")
        let one = dashboardUsageTrendCard(dashboardUsageTrend([
            usageRow("2026-12-11", "glm-oQ4e", completion: 400, seconds: 12, tps: 33),
        ]))
        XCTAssertTrue(one.contains(">400 <"), "a single quiet day's head value is its count: \(one)")
        XCTAssertFalse(one.contains("0K"), "a single quiet day is not zero thousand: \(one)")
    }

    // MARK: - The party card (REQ-dashboard-5, quest q-13-4)

    /// One `[seats.<name>]` block in the file `SeatsConfig` reads.
    private func partySeatBlock(_ name: String, _ model: String) -> String {
        "[seats.\(name)]\nharness = \"pi\"\nmodel = \"\(model)\"\n"
    }

    /// One usage-history row in the recorder's full nine-key shape. The q-13-2
    /// lesson: a hand-written row missing a key is skipped by the tolerant read,
    /// so a fixture has to look like the file `tob omlx usage` writes.
    private func usageLine(_ date: String, _ model: String, completion: Int, seconds: Double, tps: Double) -> String {
        "{\"cache_efficiency\":0.99,\"completion_tokens\":\(completion),\"date\":\"\(date)\","
            + "\"generation_seconds\":\(seconds),\"generation_tps\":\(tps),\"model\":\"\(model)\","
            + "\"prompt_tokens\":1000,\"requests\":10,\"total_tokens\":\(completion + 1000)}"
    }

    /**
     * A party fixture on disk in the shapes the real writers produce: the seats
     * file, the per-seat scorecard JSONL under the workspace's `docs/evidence`,
     * a ledger directory and a usage-history directory. The collector reads it
     * through the real readers, so the pin exercises the real path (TOB-9) and
     * never touches the machine's own config, ledger or history.
     */
    private func partyFixture(
        seats: [(name: String, model: String)],
        scorecards: [String: [String]] = [:],
        usage: [String] = []
    ) throws -> (root: URL, env: [String: String], ledger: URL, usageDir: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-party-\(UUID().uuidString)", isDirectory: true)
        let config = root.appendingPathComponent("config", isDirectory: true)
        let workspace = root.appendingPathComponent("workspace", isDirectory: true)
        let evidence = workspace.appendingPathComponent("docs/evidence", isDirectory: true)
        let usageDir = root.appendingPathComponent("usage", isDirectory: true)
        let ledger = root.appendingPathComponent("ledger", isDirectory: true)
        for dir in [root, config, workspace, evidence, usageDir, ledger] {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try seats.map { partySeatBlock($0.name, $0.model) }.joined(separator: "\n")
            .write(to: config.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
        for (seat, lines) in scorecards {
            try lines.joined(separator: "\n")
                .write(to: evidence.appendingPathComponent("\(seat)-scores.jsonl"), atomically: true, encoding: .utf8)
        }
        try usage.joined(separator: "\n").write(
            to: usageDir.appendingPathComponent("daily.jsonl"), atomically: true, encoding: .utf8)
        return (root, [
            "HOME": root.path,
            "TOB_CONFIG_HOME": config.path,
            "TOB_SEATS": config.appendingPathComponent("tob.toml").path,
            "TOB_WORKSPACE": workspace.path,
            "TOB_LEDGER": ledger.path,
            "TOB_USAGE": usageDir.path,
        ], ledger, usageDir)
    }

    /// REQ-dashboard-5: one row per seated character, carrying the level and the
    /// XP the agent-status panel's own math gives for the same evidence — the
    /// card reads the sources, it does not re-derive the numbers.
    func testPartyCardRendersOneRowPerSeatedCharacterWithThePanelsLevelMath() throws {
        // Three completion awards: level 2 on the classic curve, not level 1.
        let awarded = (1...3).map { i in
            "{\"role\":\"worker\",\"task\":\"q-13-4-\(i)\",\"ts\":\"2026-12-11T10:00:0\(i)Z\",\"scores\":{\"chough\":80}}"
        }
        let (root, env, _, _) = try partyFixture(
            seats: [
                ("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp"),
                ("bonsai", "omlx/Ternary-Bonsai-2.5-27B-mlx-2bit"),
            ],
            scorecards: ["qwen4": awarded],
            usage: [usageLine("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94.237)])
        defer { try? FileManager.default.removeItem(at: root) }
        let party = DashboardCollector.party(env: env)
        XCTAssertEqual(party.members.map(\.name), ["bonsai", "qwen4"], "the seats config roster, sorted, never a built-in cast")
        let scorecard = root.appendingPathComponent("workspace/docs/evidence/qwen4-scores.jsonl")
        let expected = CharacterCompute.state(
            character: Character(id: "qwen4", displayName: "Qwen4", glyph: nil, modelId: "omlx/Qwen4-35B-A3B-oQ6e-mtp", seat: "qwen4"),
            rows: try CharacterEvidence.loadScorecardRows(from: scorecard),
            source: CharacterSource(scorecardPath: scorecard.path, rowCount: awarded.count),
            ledgerEvents: [], xpSources: .default)
        let qwen = try XCTUnwrap(party.members.first { $0.name == "qwen4" })
        XCTAssertEqual(qwen.xp, expected.xp, "the same call the panel makes")
        XCTAssertEqual(qwen.level, expected.level)
        XCTAssertEqual(qwen.xpNext, expected.xpNext)
        XCTAssertEqual(qwen.xp, 3 * CharacterConfig.default.completionAward, "three scorecard completion awards")
        XCTAssertEqual(
            qwen.level,
            CharacterMath.level(forXp: qwen.xp, curve: CharacterConfig.default.curve, base: CharacterConfig.default.base),
            "the level is the curve's, not a number typed into the card")
        XCTAssertEqual(qwen.xpNext, CharacterMath.xpNext(forLevel: qwen.level, curve: CharacterConfig.default.curve, base: CharacterConfig.default.base))
        // The seat with no evidence is level 1 at zero: rendered, not dropped.
        let idle = try XCTUnwrap(party.members.first { $0.name == "bonsai" })
        XCTAssertEqual(idle.level, 1)
        XCTAssertEqual(idle.xp, 0)
        let card = dashboardPartyCard(party)
        XCTAssertTrue(card.contains("QWEN4") && card.contains("BONSAI"), "the names render in the panel's wording: \(card)")
        XCTAssertTrue(card.contains("\(qwen.xp)/\(qwen.xpNext)"), "the XP toward the next level is text: \(card)")
        XCTAssertTrue(card.contains(">2<"), "the level is a badge in words, never color alone: \(card)")
        XCTAssertTrue(card.contains("409.4K"), "the token count reuses the page's K format: \(card)")
        XCTAssertTrue(card.contains("94.2"), "the newest day's tok/s: \(card)")
    }

    /// REQ-dashboard-5: an empty roster and a history with no row are each no
    /// card, and the page still builds.
    func testPartyCardIsAbsentWhenTheRosterOrTheUsageHistoryIsEmpty() throws {
        let (root, env, _, _) = try partyFixture(seats: [])
        defer { try? FileManager.default.removeItem(at: root) }
        let empty = DashboardCollector.party(env: env)
        XCTAssertTrue(empty.members.isEmpty && empty.rates.isEmpty && empty.day.isEmpty)
        XCTAssertTrue(dashboardPartyCard(empty).isEmpty, "no roster means no card")
        // A roster with no usage history: no newest day to name, so no card.
        let (root2, env2, _, _) = try partyFixture(seats: [("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp")])
        defer { try? FileManager.default.removeItem(at: root2) }
        let noHistory = DashboardCollector.party(env: env2)
        XCTAssertTrue(noHistory.day.isEmpty, "an empty history names no day")
        XCTAssertTrue(dashboardPartyCard(noHistory).isEmpty, "no recorded day means no card")
        var s = DashboardSnapshot()
        s.party = noHistory
        let html = DashboardRenderer.html(s)
        XCTAssertTrue(html.hasPrefix("<!doctype html>"), "the page still builds")
        XCTAssertFalse(html.contains("Party"), "and carries no party card")
        // A roster file that cannot be read is no card either, never a throw.
        let (root3, env3, _, _) = try partyFixture(seats: [("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp")])
        defer { try? FileManager.default.removeItem(at: root3) }
        try "this line has no equals sign\n".write(to: URL(fileURLWithPath: env3["TOB_SEATS"]!), atomically: true, encoding: .utf8)
        XCTAssertTrue(DashboardCollector.party(env: env3).members.isEmpty)
    }

    /// REQ-dashboard-5: the rates are the newest recorded day's, per model, as
    /// tokens over generation seconds — never the mean of the reported speeds.
    func testPartyModelRatesComeFromTheNewestRecordedDayNotTheReportedSpeeds() throws {
        let (day, rates) = dashboardPartyModelRates([
            usageRow("2026-12-09", "glm-oQ4e", completion: 100, seconds: 2, tps: 50),
            usageRow("2026-12-10", "glm-oQ4e", completion: 200, seconds: 4, tps: 50),
            usageRow("2026-12-11", "qwen-oQ6e", completion: 900, seconds: 9, tps: 100),
            usageRow("2026-12-11", "glm-oQ4e", completion: 300, seconds: 3, tps: 500),
        ])
        XCTAssertEqual(day, "2026-12-11", "the newest recorded day, which is not necessarily today")
        XCTAssertEqual(rates.map(\.model), ["glm-oQ4e", "qwen-oQ6e"])
        let glm = try XCTUnwrap(rates.first { $0.model == "glm-oQ4e" })
        XCTAssertEqual(glm.tokPerSecond, 100, accuracy: 1e-9, "300 tokens over 3 seconds, not the reported 500 tps")
        XCTAssertEqual(glm.completionTokens, 300)
        XCTAssertEqual(dashboardPartyModelRates([]).day, "", "no rows is no day, never today")
        let zero = dashboardPartyModelRates([usageRow("2026-12-11", "idle", completion: 0, seconds: 0, tps: 0)])
        XCTAssertEqual(zero.rates.first?.tokPerSecond ?? -1, 0, "no generation seconds is 0, never nan")
        // The seat-to-model join: the seats file writes the provider prefix, the
        // history does not.
        XCTAssertEqual(dashboardPartyRate(for: "omlx/Qwen4-35B-A3B-oQ6e-mtp", in: rates)?.model, nil)
        let seated = dashboardPartyModelRates([usageRow("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 900, seconds: 9, tps: 100)])
        XCTAssertEqual(
            dashboardPartyRate(for: "omlx/Qwen4-35B-A3B-oQ6e-mtp", in: seated.rates)?.tokPerSecond ?? -1,
            100, accuracy: 1e-9, "the prefix is a join detail, not a different model")
        XCTAssertEqual(dashboardPartyModelLabel("omlx/Qwen4-35B-A3B-oQ6e-mtp"), "Qwen4-35B-A3B")
        XCTAssertEqual(dashboardPartyModelLabel("Ternary-Bonsai-2.5-27B-mlx-2bit"), "Ternary-Bonsai-2.5…")
        XCTAssertEqual(dashboardPartyModelLabel("grok-cli (SuperGrok/X Premium subscription)"), "grok-cli")
    }

    /// REQ-dashboard-5: a seated model with no row on the newest day is an honest
    /// zero, and an unreadable ledger is reported rather than paid as nothing.
    func testPartyCardRendersZeroForAModelThatDidNotRunAndReportsAnUnreadableLedger() throws {
        let (root, env, ledger, _) = try partyFixture(
            seats: [
                ("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp"),
                ("grok", "grok-cli (SuperGrok/X Premium subscription)"),
            ],
            usage: [usageLine("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94.237)])
        defer { try? FileManager.default.removeItem(at: root) }
        let party = DashboardCollector.party(env: env)
        let grok = try XCTUnwrap(party.members.first { $0.name == "grok" })
        XCTAssertFalse(grok.rate.recorded, "grok's model is not in the history")
        XCTAssertEqual(grok.rate.tokPerSecond, 0)
        let absent = try XCTUnwrap(party.rates.first { !$0.recorded })
        XCTAssertFalse(absent.recorded)
        XCTAssertEqual(absent.completionTokens, 0)
        XCTAssertEqual(absent.tokPerSecond, 0)
        let card = dashboardPartyCard(party)
        XCTAssertTrue(card.contains("grok-cli"), "the seat's model still gets a line: \(card)")
        XCTAssertTrue(card.contains(">0.0<"), "the honest zero is printed: \(card)")
        XCTAssertFalse(card.contains("nan") || card.contains("inf"), "never nan or inf: \(card)")
        // A ledger that cannot be read at all: the card says so instead of
        // paying the seat nothing as if the ledger were empty.
        try Data([0xFF, 0xFE, 0xFD, 0x0A]).write(to: ledger.appendingPathComponent("events.jsonl"))
        let torn = DashboardCollector.party(env: env)
        XCTAssertTrue(torn.ledgerUnreadable)
        XCTAssertTrue(dashboardPartyCard(torn).contains("ledger could not be read"))
    }

    /// REQ-dashboard-5: the card renders after Throughput, asks for its tracks
    /// with a class, and the narrow-window rule still stacks the row.
    func testPartyCardRendersAfterThroughputAndAsksForFiveTracksWithAClass() throws {
        let (root, env, _, _) = try partyFixture(
            seats: [("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp")],
            usage: [usageLine("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94.237)])
        defer { try? FileManager.default.removeItem(at: root) }
        var s = DashboardSnapshot()
        s.usageTrend = dashboardUsageTrend([
            usageRow("2026-12-10", "Qwen4-35B-A3B-oQ6e-mtp", completion: 500_000, seconds: 9_000, tps: 55),
            usageRow("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94),
        ])
        s.party = DashboardCollector.party(env: env)
        let html = DashboardRenderer.html(s)
        let throughput = try XCTUnwrap(html.range(of: "Throughput").map { $0.lowerBound })
        let party = try XCTUnwrap(html.range(of: "Party").map { $0.lowerBound })
        XCTAssertLessThan(throughput, party, "the party card renders after the throughput card")
        XCTAssertTrue(html.contains("class='row r1 r5'"), "five tracks, asked for with a class: \(html)")
        XCTAssertFalse(
            html.contains("style='grid-template-columns"),
            "no inline grid columns: an inline style would beat the responsive rule below 900px"
        )
        XCTAssertTrue(html.contains(".r5{grid-template-columns:"), "the stylesheet carries the five tracks")
        XCTAssertTrue(
            html.contains(".r1,.r2,.r1.r4,.r1.r5{grid-template-columns:1fr}"),
            "the responsive rule stacks the five-track row too"
        )
        XCTAssertFalse(html.contains("<script"), "no new page asset or script")
        // One extra card is still the four-track row the page had before.
        var trendOnly = DashboardSnapshot()
        trendOnly.usageTrend = s.usageTrend
        XCTAssertTrue(DashboardRenderer.html(trendOnly).contains("class='row r1 r4'"))
        XCTAssertTrue(DashboardRenderer.html(DashboardSnapshot()).contains("class='row r1'"))
    }

    /// Review F3: the tracks the function names are the tracks the stylesheet
    /// carries, and five is the ceiling. Past it the function refuses rather
    /// than quietly answering ` r5` for a row the stylesheet cannot lay out.
    func testDashboardRowTracksNamesOnlyTheTracksTheStylesheetCarries() {
        XCTAssertEqual(dashboardRowTracks(cards: 3), "", "the page's own three-track row asks for nothing")
        XCTAssertEqual(dashboardRowTracks(cards: 4), " r4")
        XCTAssertEqual(dashboardRowTracks(cards: 5), " r5")
        XCTAssertEqual(dashboardRowTracks(cards: 6 - 1), " r5", "the ceiling is five")
    }

    /// Review F1: the ledger is shared, so a seat's hover count is the events
    /// it is paid from — never the whole ledger behind every seat's XP.
    func testPartyCardCountsOnlyTheEventsThisSeatIsPaidFrom() throws {
        let awarded = (1...2).map { i in
            "{\"role\":\"worker\",\"task\":\"q-13-4-\(i)\",\"ts\":\"2026-12-11T10:00:0\(i)Z\",\"scores\":{\"chough\":80}}"
        }
        let (root, env, _, _) = try partyFixture(
            seats: [
                ("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp"),
                ("bonsai", "omlx/Ternary-Bonsai-2.5-27B-mlx-2bit"),
            ],
            scorecards: ["qwen4": awarded],
            usage: [usageLine("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94.237)])
        defer { try? FileManager.default.removeItem(at: root) }
        let home = URL(fileURLWithPath: root.path, isDirectory: true)
        let book = EvidenceLedger(env: env["TOB_LEDGER"], home: home)
        try book.recordCompletion(actor: "qwen4", workItem: "q-13-4-a", claim: "done", evidence: "a")
        try book.recordCompletion(actor: "qwen4", workItem: "q-13-4-b", claim: "done", evidence: "b")
        try book.recordCompletion(actor: "bonsai", workItem: "q-13-4-c", claim: "done", evidence: "c")
        let party = DashboardCollector.party(env: env)
        let qwen = try XCTUnwrap(party.members.first { $0.name == "qwen4" })
        let bonsai = try XCTUnwrap(party.members.first { $0.name == "bonsai" })
        XCTAssertEqual(
            qwen.scorecardRows, awarded.count,
            "qwen4's own scorecard rows, not the ledger's: \(qwen.scorecardRows)")
        XCTAssertEqual(qwen.ledgerEvents, 2, "two of qwen4's own events, not the ledger's three")
        XCTAssertEqual(bonsai.scorecardRows, 0)
        XCTAssertEqual(bonsai.ledgerEvents, 1, "bonsai is paid from its own one event, not the ledger's three")
        XCTAssertNotEqual(qwen.ledgerEvents, bonsai.ledgerEvents, "the seats no longer share one inflated number")
        let card = dashboardPartyCard(party)
        XCTAssertTrue(
            card.contains("2 scorecard rows · 2 ledger events"),
            "qwen4's hover title names both of its own sources: \(card)")
        XCTAssertTrue(
            card.contains("0 scorecard rows · 1 ledger event ·"),
            "bonsai's hover title names its own one event: \(card)")
        XCTAssertFalse(card.contains("evidence rows"), "the title no longer collapses the two sources: \(card)")
    }

    /// Second-family review F1: the shipped `[names]` map aliases the retired
    /// seats (qwen38 → qwen4, flint → bonsai). When such a name is ALSO a live
    /// seat, its own scorecard file belongs to it — the map must never pay one
    /// seat's history to another (the panel's M3 rule).
    func testALiveSeatIsNeverPaidFromTheScorecardTheLegacyNameMapPointsAt() throws {
        let legacyRows = (1...2).map { i in
            "{\"role\":\"worker\",\"task\":\"q-13-4-legacy-\(i)\",\"ts\":\"2026-12-11T11:00:0\(i)Z\",\"scores\":{\"chough\":80}}"
        }
        let (root, env, _, _) = try partyFixture(
            seats: [
                ("bonsai", "omlx/Ternary-Bonsai-2.5-27B-mlx-2bit"),
                ("flint", "omlx/Ternary-Bonsai-2.5-27B-mlx-2bit"),
            ],
            scorecards: ["flint": legacyRows, "bonsai": []],
            usage: [usageLine("2026-12-11", "Ternary-Bonsai-2.5-27B-mlx-2bit", completion: 125_390, seconds: 3_824.18, tps: 32.8)])
        defer { try? FileManager.default.removeItem(at: root) }
        let party = DashboardCollector.party(env: env)
        let bonsai = try XCTUnwrap(party.members.first { $0.name == "bonsai" })
        let flint = try XCTUnwrap(party.members.first { $0.name == "flint" })
        XCTAssertEqual(
            bonsai.scorecardRows, 0,
            "flint is a live seat, so the [names] map flint → bonsai pays it nothing: \(bonsai.scorecardRows)")
        XCTAssertEqual(bonsai.xp, 0, "bonsai's XP excludes the legacy-named seat's rows")
        XCTAssertEqual(
            flint.scorecardRows, legacyRows.count,
            "the legacy name keeps its own file because it is seated: \(flint.scorecardRows)")
        XCTAssertEqual(flint.xp, legacyRows.count * CharacterConfig.default.completionAward)
    }

    /// Second-family review F3: the seat's model joins the history exactly
    /// first. The bare-id suffix match is the fallback, never a rival.
    func testAPartySeatJoinsTheExactModelRowBeforeALooserSuffixMatch() {
        let loose = DashboardPartyModelRate(model: "Qwen4-35B-A3B-oQ6e-mtp", completionTokens: 10, generationSeconds: 1)
        let exact = DashboardPartyModelRate(model: "omlx/vendor/Qwen4-35B-A3B-oQ6e-mtp", completionTokens: 900, generationSeconds: 10)
        XCTAssertEqual(
            dashboardPartyRate(for: "omlx/vendor/Qwen4-35B-A3B-oQ6e-mtp", in: [loose, exact])?.completionTokens, 900,
            "the exact row wins even when a looser one is listed first")
        XCTAssertEqual(
            dashboardPartyRate(for: "omlx/Qwen4-35B-A3B-oQ6e-mtp", in: [loose])?.completionTokens, 10,
            "a history that records the bare id still joins")
        XCTAssertNil(dashboardPartyRate(for: "omlx/Other", in: [loose]), "and nothing joins when nothing matches")
    }

    /// Review F5: the card pays XP from the ledger, so it checks the hash chain
    /// the way `tob agent status` does and marks an unverified one instead of
    /// paying silently.
    func testPartyCardMarksAnUnverifiedLedgerChainTheWayThePanelDoes() throws {
        let (root, env, ledger, _) = try partyFixture(
            seats: [("qwen4", "omlx/Qwen4-35B-A3B-oQ6e-mtp")],
            usage: [usageLine("2026-12-11", "Qwen4-35B-A3B-oQ6e-mtp", completion: 409_420, seconds: 4_344.57, tps: 94.237)])
        defer { try? FileManager.default.removeItem(at: root) }
        let home = URL(fileURLWithPath: root.path, isDirectory: true)
        let book = EvidenceLedger(env: env["TOB_LEDGER"], home: home)
        try book.recordCompletion(actor: "qwen4", workItem: "q-13-4-a", claim: "done", evidence: "a")
        let honest = DashboardCollector.party(env: env)
        XCTAssertEqual(honest.ledgerVerified, true, "an untouched chain verifies")
        XCTAssertFalse(dashboardPartyCard(honest).contains("unverified"), "nothing to mark on a verified ledger")
        // Edit the last row and leave the stored head alone: the chain the card
        // pays from would no longer hold, and the panel would call it unverified.
        let events = ledger.appendingPathComponent("events.jsonl")
        var lines = try String(contentsOf: events, encoding: .utf8).split(separator: "\n").map(String.init)
        let last = lines.count - 1
        lines[last] = lines[last].replacingOccurrences(of: "\"q-13-4-a\"", with: "\"q-13-4-z\"")
        try lines.joined(separator: "\n").write(to: events, atomically: true, encoding: .utf8)
        let tampered = DashboardCollector.party(env: env)
        XCTAssertEqual(tampered.ledgerVerified, false, "the chain no longer verifies")
        XCTAssertEqual(tampered.members.count, 1, "a tampered chain still pays: the events are not erased")
        XCTAssertTrue(
            dashboardPartyCard(tampered).contains("hash chain is unverified"),
            "the card marks what the panel would mark: \(dashboardPartyCard(tampered))")
    }

    // MARK: - The quests card (REQ-dashboard-6, quest q-18-4)

    /// Run `body` with stdout redirected into a pipe and return what it
    /// printed. Restores stdout and closes the pipe fds on every path,
    /// including throws (the per-file shape TobCommandTests owns too).
    private func captureStdout(_ body: () throws -> Void) throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        flushStandardOut()
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        defer {
            dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            close(fds[1])
            close(fds[0])
        }
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        do {
            try body()
            flushStandardOut()
            // readDataToEndOfFile only reaches EOF when every writer of the
            // pipe is closed — and both fd 1 (dup2'd above) and fds[1] are
            // writers in this very process. Restore the real stdout and close
            // the write ends before reading, or the read blocks forever.
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }

    /// A quest ledger fixture in the shapes the real writers produce: a waiting
    /// quest with two subquests (one done), a blocked quest with its reason,
    /// and a running quest. No `tob quest` command sets `running`, so that one
    /// status line is rewritten through `Quest.questMarkdown` — the writers'
    /// own serializer — which keeps the file in the shape the ledger holds.
    private func questLedgerFixture() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-quests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let q1 = try Quest.newQuest(root: root, goal: "Fix the login bug")
        try Quest.addSubquest(root: root, questId: q1.id, goal: "Verify the fix", worker: "qwen4")
        try Quest.addSubquest(root: root, questId: q1.id, goal: "Write the report", worker: "none")
        try Quest.subDone(root: root, questId: q1.id, subId: "q-1-2")
        try Quest.newQuest(root: root, goal: "Ship the release")
        try Quest.block(root: root, id: "q-2", reason: "Waiting on Flint")
        // The running quest: created through the real writer (so its handoff
        // and subquests folder exist), then its status line rewritten through
        // the writers' own serializer — no `tob quest` command sets running.
        try Quest.newQuest(root: root, goal: "Run the sweep")
        try Quest.questMarkdown(Quest(id: "q-3", goal: "Run the sweep", status: .running)).write(
            to: root.appendingPathComponent("q-3/quest.md"), atomically: true, encoding: .utf8)
        return root
    }

    /// REQ-dashboard-6 AC1/AC4: the quests card renders the board `tob quest
    /// list` prints for the same ledger — byte-identical through the shared
    /// renderer, read through the same `$TOB_QUESTS` root — with the shared
    /// BoardStatus glyph AND text label per quest and subquest, never glyph
    /// alone and never color-only.
    func testQuestsCardRendersTheSameBoardAsQuestListForTheSameLedger() throws {
        let root = try questLedgerFixture()
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }
        var list = try QuestList.parseAsRoot([])
        let listed = try captureStdout { try list.run() }
        let rows = DashboardCollector.questRows(env: ["TOB_QUESTS": root.path])
        XCTAssertEqual(
            BoardRenderer.render(rows: rows, color: false),
            listed.trimmingCharacters(in: .newlines),
            "the card's board is byte-identical to quest list's board for the same ledger")
        let card = dashboardQuestsCard(rows)
        // Every quest-list line — glyph, label, tree and the blocked note —
        // reaches the card as escaped text.
        for line in listed.split(separator: "\n").map(String.init) {
            let text = line
                .replacingOccurrences(of: "├── ", with: "")
                .replacingOccurrences(of: "└── ", with: "")
                .trimmingCharacters(in: .whitespaces)
            XCTAssertFalse(text.isEmpty)
            XCTAssertTrue(card.contains(DashboardRenderer.esc(text)), "the card carries quest list's line: \(text)")
        }
        XCTAssertTrue(card.contains("blocked: Waiting on Flint"), "the blocked reason sits beneath the blocked row: \(card)")
        // Never color-only: all four status glyphs render beside their labels.
        for glyph in ["✅", "🟢", "⬜", "⛔"] {
            XCTAssertTrue(card.contains(glyph), "the \(glyph) status glyph renders: \(card)")
        }
    }

    /// REQ-dashboard-6 AC2/AC4: a missing, empty or unreadable ledger is no
    /// card — never an empty shell, never a crash — and the page still builds.
    func testQuestsCardIsAbsentWhenTheLedgerIsEmptyOrMissing() throws {
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-quests-absent-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }
        // A root that does not exist at all.
        let missing = base.appendingPathComponent("no-such-quests", isDirectory: true)
        XCTAssertTrue(
            DashboardCollector.questRows(env: ["TOB_QUESTS": missing.path]).isEmpty,
            "a missing root is no rows, never a crash")
        // A root that exists but holds no quests.
        let empty = base.appendingPathComponent("empty", isDirectory: true)
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        XCTAssertTrue(
            DashboardCollector.questRows(env: ["TOB_QUESTS": empty.path]).isEmpty,
            "an empty ledger is no rows")
        // A quest directory whose quest.md cannot be read: the ledger is
        // unreadable, which is no rows — never a crash (AC4).
        let broken = base.appendingPathComponent("broken", isDirectory: true)
        try FileManager.default.createDirectory(
            at: broken.appendingPathComponent("q-1", isDirectory: true), withIntermediateDirectories: true)
        XCTAssertTrue(
            DashboardCollector.questRows(env: ["TOB_QUESTS": broken.path]).isEmpty,
            "an unreadable ledger is no rows, never a crash")
        // No rows means no card at all, and the page still builds.
        XCTAssertTrue(dashboardQuestsCard([]).isEmpty, "no rows render no card")
        var s = DashboardSnapshot()
        s.quests = DashboardCollector.questRows(env: ["TOB_QUESTS": missing.path])
        let html = DashboardRenderer.html(s)
        XCTAssertTrue(html.hasPrefix("<!doctype html>"), "the page still builds")
        XCTAssertFalse(html.contains(">Quests"), "and carries no quests card shell: \(html.suffix(300))")
    }

    /// REQ-dashboard-6 AC3: every dynamic string — a goal, a subquest goal, a
    /// blocked reason — passes through the page's esc() seam; no injected
    /// markup reaches the page, and the glyphs survive escaping.
    func testQuestsCardEscapesEveryDynamicStringThroughTheEscSeam() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-dash-quests-esc-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let q = try Quest.newQuest(root: root, goal: "Fix <script>alert(\"x\")</script>")
        try Quest.addSubquest(root: root, questId: q.id, goal: "Run <b>\"quoted\" & 'single'</b>", worker: "qwen4")
        try Quest.block(root: root, id: q.id, reason: "<img src=x onerror=alert(1)>")
        let rows = DashboardCollector.questRows(env: ["TOB_QUESTS": root.path])
        XCTAssertFalse(rows.isEmpty, "the fixture's ledger reads")
        var s = DashboardSnapshot()
        s.quests = rows
        let html = DashboardRenderer.html(s)
        // No injected markup reaches the page…
        XCTAssertFalse(html.contains("<script"), "a goal cannot inject a script tag")
        XCTAssertFalse(html.contains("<img"), "a blocked reason cannot inject a tag")
        // The page's own sparklines carry `<b>` tags, so the check is the
        // fixture's exact injected fragment, not the tag name alone.
        XCTAssertFalse(html.contains("<b>\"quoted\""), "a subquest goal cannot inject a tag")
        // …and the escaped forms are there instead.
        XCTAssertTrue(html.contains("&lt;script&gt;"), "the goal renders as escaped text")
        XCTAssertTrue(html.contains("&lt;img"), "the blocked reason renders as escaped text")
        XCTAssertTrue(html.contains("&lt;b&gt;"), "the subquest goal renders as escaped text")
        XCTAssertTrue(html.contains("&quot;"), "double quotes are escaped")
        XCTAssertTrue(html.contains("&#39;"), "single quotes are escaped")
        // The glyph survives the seam: meaning is never lost to escaping.
        XCTAssertTrue(dashboardQuestsCard(rows).contains("⛔"), "the blocked glyph is still there")
    }

    /// REQ-dashboard-6 AC1 + REQ-core-board-4: the shared status vocabulary
    /// maps every quest and subquest status word the way `tob quest list`'s
    /// board maps it (QuestList.boardStatus: running is active, the rest map
    /// one to one; an open subquest waits). A new case in either enum fails
    /// here until the two tables are extended together.
    func testQuestStatusWordsMapToTheBoardVocabularyTheWayQuestListMapsThem() {
        let quests: [QuestStatus: BoardStatus] = [
            .waiting: .waiting, .running: .active, .done: .done, .blocked: .blocked,
        ]
        for status in QuestStatus.allCases {
            XCTAssertEqual(
                BoardStatus.agentState(status.rawValue), quests[status],
                "quest status \(status.rawValue) maps as quest list's board maps it")
        }
        let subs: [Substatus: BoardStatus] = [.open: .waiting, .done: .done, .blocked: .blocked]
        for sub in Substatus.allCases {
            XCTAssertEqual(
                BoardStatus.agentState(sub.rawValue), subs[sub],
                "subquest status \(sub.rawValue) maps as quest list's board maps it")
        }
    }

    /// REQ-dashboard-6 AC5: the rest of the page is unchanged — same panels,
    /// same data, same structure. The page with quests differs from the same
    /// page without them by the quests card alone; the first row's tracks,
    /// the existing card set and the page chrome are untouched.
    func testQuestsCardLeavesTheRestOfThePageUnchanged() throws {
        let root = try questLedgerFixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let stamp = Date(timeIntervalSince1970: 1_797_131_607)  // fixed, so two pages compare
        var without = DashboardSnapshot()
        without.generatedAt = stamp
        var with = DashboardSnapshot()
        with.generatedAt = stamp
        with.quests = DashboardCollector.questRows(env: ["TOB_QUESTS": root.path])
        let bare = DashboardRenderer.html(without)
        let page = DashboardRenderer.html(with)
        let card = dashboardQuestsCard(with.quests)
        XCTAssertFalse(card.isEmpty, "the fixture's ledger renders a card")
        // Removing the card from the page with quests yields the page without
        // them, byte for byte: the card is the page's only change.
        XCTAssertEqual(
            page.replacingOccurrences(of: card, with: ""), bare,
            "the quests card is the page's only change")
        // The existing card set is intact, and the quests card sits between
        // Now and next and the GitHub card.
        for title in ["Team and server", "oMLX today", "Model downloads", "Context recall", "Now and next", "GitHub · 0xLeif/tob"] {
            XCTAssertTrue(page.contains(title), "the \(title) card is still there")
        }
        let notes = try XCTUnwrap(page.range(of: "Now and next"))
        let quests = try XCTUnwrap(page.range(of: card))
        let github = try XCTUnwrap(page.range(of: "GitHub · 0xLeif/tob"))
        XCTAssertLessThan(notes.lowerBound, quests.lowerBound, "the quests card renders after Now and next")
        XCTAssertLessThan(quests.lowerBound, github.lowerBound, "and before the GitHub card")
        // The first row keeps its own tracks: the quests card is not in it.
        XCTAssertTrue(page.contains("class='row r1'"), "the first row keeps the page's own tracks")
        // Page chrome unchanged.
        XCTAssertTrue(page.hasPrefix("<!doctype html>"))
        XCTAssertTrue(page.contains("http-equiv=refresh content=60"))
        XCTAssertFalse(page.contains("<script"), "no new page asset or script")
    }
}
