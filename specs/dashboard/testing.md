---
spec: dashboard.spec.md
---

# Dashboard — testing

## Automated Testing

All in `Tests/TobKitTests/DashboardTests.swift`, run with `swift test` (also in CI,
`.github/workflows/ci.yml`):

| Test | Type | What It Covers |
|------|------|----------------|
| `testModelKeyFromAgentName` | XCTest | Terminal-name → team-model mapping (glm/orch/lead, qwen/chk/check, else flint; non-pi → nil) (REQ-dash-5). |
| `testDownloadRateAndETA` | XCTest | Speed/ETA math from two samples; nil previous → no speed; shrinking folder → no speed (REQ-dash-3). |
| `testDownloadStatusReadsOnlyTheLastRun` | XCTest | Status from log lines after the last `START`: restarted download not reported failed; done/failed/downloading/stopped (REQ-dash-2, REQ-dash-3). |
| `testRateWindowKeepsFifteenMinutesAndUsesTheOldestAsBaseline` | XCTest | 15-min window keeps the right samples, oldest as baseline; burst averaging (4.8 GB / 800 s → 6 MB/s, ETA 800 s) (REQ-dash-3). |
| `testTaskConfigLoadsAndExpandsHome` | XCTest | `task.json` decode + `~` expansion; missing file → nil; Pi session folder encoding (`--home-someone-Dev-clone--`) (REQ-dash-2). |
| `testPageWithoutATaskSaysHowToAddOne` | XCTest | Empty-snapshot page says "Add task.json" and hard-codes nothing from one day's task (REQ-dash-2, REQ-dash-4). |
| `testDownloadPercentIsCappedAndDoneIsFull` | XCTest | `DashboardDownload.percent`: 25 % mid-flight, capped at 100, `done` = 100 (REQ-dash-4). |
| `testHistoryKeepsThreeHoursAndAtMost180Points` | XCTest | `dashboardTrimHistory`: 4-h-old point dropped, capped at 180, order preserved (REQ-dash-2). |
| `testParseScorecardKeepsTeamModelsOnly` | XCTest | SCORECARD.md table parsing: team models only (Gemma excluded), per-area values, gates text cleaned (REQ-dash-2). |
| `testParseRecallKeepsFirstUncachedRun` | XCTest | recall.jsonl parsing: first result per model+size kept, non-JSON lines skipped (REQ-dash-2). |
| `testRendererPiecesNeverRelyOnColorAlone` | XCTest | Chips/heat cells/bar charts carry icons + numbers; nil heat cell → muted dash; sparkline with 1 point → "Collecting" (REQ-dash-4). |
| `testFullPageRendersFromAnEmptySnapshot` | XCTest | Full `html()` from an empty snapshot: doctype, refresh meta, `✕ down` for missing server, no `nan`/`inf` (REQ-dash-4). |

Gap (honest): the collectors (`DashboardCollector.collect`, `agents()`, `downloads()`,
`piTask()`, `github()`, `comfyUp()`) and the LaunchAgent install/uninstall paths have no
automated tests — they shell out to `hc`/`git`/`gh`/`launchctl` and are covered only by
manual runs below.

## Manual Testing

- [ ] `tob dashboard run --once --data-dir /tmp/tob-dash-test`: writes `index.html` + `state.json`, prints `Wrote /tmp/tob-dash-test/index.html`, exits 0 (REQ-dash-1).
- [ ] `tob dashboard run --interval 5 --once` vs `--interval 2`: both build (interval clamps to minimum 10 in the loop; `--once` exits before sleeping) (REQ-dash-1).
- [ ] Open the page in a browser: KPI cards populated from the live oMLX server; team diagram shows the three models with loaded markers matching `tob omlx status`; agents card matches `hc ls` (REQ-dash-2, REQ-dash-4).
- [ ] Agent-task card: with a `task.json` in the data dir, commits after `base`, uncommitted count, and current step match the clone's real state; with no `task.json`, the card says to add one (REQ-dash-2).
- [ ] GitHub card: PR list and CI runs match `gh pr list -R 0xLeif/tob` and `gh run list -R 0xLeif/tob`; a second rebuild within 4 minutes does not re-query GitHub (cache) (REQ-dash-2).
- [ ] Recalibrate: the recall table matches `context-tests-2026-11-21/recall.jsonl`; ratings match the SCORECARD (team models only) (REQ-dash-2).
- [ ] `tob dashboard open`: opens the page; if the page is > 3 min old it rebuilds first; hint line appears when the LaunchAgent is not installed (REQ-dash-6).
- [ ] `tob dashboard install` → `launchctl print gui/$(id -u)/dev.0xleif.tob.dashboard` shows the agent; the log `~/Library/Logs/tob-dashboard.log` grows each minute; kill the process and the agent restarts it (KeepAlive) (REQ-dash-7).
- [ ] `tob dashboard install --binary /nonexistent` exits non-zero with the `No executable tob at …` message (REQ-dash-7).
- [ ] `tob dashboard uninstall`: agent gone, plist removed, `index.html` and `state.json` still present (REQ-dash-7).
- [ ] oMLX server down: page still renders — oMLX KPI shows `✕ down`, no `nan`/`inf` anywhere (REQ-dash-4).
- [ ] Secret check: `rg -i "api_key|secret|Bearer" index.html state.json` finds nothing (TOB-4).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| `hc` missing or no terminals | Agents section empty; page still builds. |
| `downloads.json` missing or a tracked folder deleted | That download shows 0 size / `stopped`; no crash. |
| Download log has an old `FAILED` before the latest `START` | Judged by the newest run only → `downloading` if the process runs (REQ-dash-3). |
| `task.json` present but clone path missing | `git` calls return empty; task card shows configured title with zero commits. |
| Pi session folder for the clone has no `.jsonl` | Step count 0, no recent step; last activity `—`. |
| `gh` not authenticated | GitHub card shows none/0/empty; page still builds. |
| ComfyUI not running | Diagram shows `○ off` (3-s timeout, no hang). |
| `state.json` from an older version (missing `downloadWindows`) | Decodes (field is optional); download windows restart fresh. |
| Interval smaller than 10 s | Clamped to 10 (code uses `max(interval, 10)`). |
| `install` while an old agent is already loaded | Bootout first, then bootstrap; no duplicate agents. |
