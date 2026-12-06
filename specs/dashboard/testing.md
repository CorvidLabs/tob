---
spec: dashboard.spec.md
---

# Dashboard — testing

## Automated tests

The real automated tests that exist today for the dashboard module:

- `Tests/TobKitTests/DashboardTests.swift` — `DashboardTests` (run with `swift test`, also in CI `.github/workflows/ci.yml`):
  - `testModelKeyFromAgentName` — terminal-name → team-model mapping; `orch-starling-55` → glm, `chk2-starling-55` → qwen, `w-pi-tob` → deepseek, non-pi → nil (REQ-dashboard-5).
  - `testDownloadRateAndETA` — speed/ETA math; nil previous → no speed; shrinking folder → no speed (REQ-dash-3).
  - `testDownloadStatusReadsOnlyTheLastRun` — status judged from the lines after the last `START` (REQ-dashboard-2, REQ-dash-3).
  - `testRateWindowKeepsFifteenMinutesAndUsesTheOldestAsBaseline` — 15-minute window, oldest sample as baseline, burst averaging (REQ-dash-3).
  - `testTaskConfigLoadsAndExpandsHome` — `task.json` decode + `~` expansion; Pi session folder encoding (REQ-dashboard-2).
  - `testPageWithoutATaskSaysHowToAddOne` — empty snapshot page says how to add a task (REQ-dashboard-2, REQ-dash-4).
  - `testDownloadPercentIsCappedAndDoneIsFull` — percent capped at 100; `done` = 100 (REQ-dash-4).
  - `testHistoryKeepsThreeHoursAndAtMost180Points` — history trim (REQ-dashboard-2).
  - `testParseScorecardKeepsTeamModelsOnly` — SCORECARD table parsing, team models only (REQ-dashboard-2).
  - `testParseRecallKeepsFirstUncachedRun` — recall.jsonl parsing, first uncached run kept (REQ-dashboard-2).
  - `testRendererPiecesNeverRelyOnColorAlone` — chips/heat cells/bars carry icon + number text (REQ-dash-4).
  - `testFullPageRendersFromAnEmptySnapshot` — full `html()` from an empty snapshot; doctype, refresh meta, `✕ down`, no `nan`/`inf` (REQ-dash-4).

Automated coverage of the module's REQ ids (`REQ-dash-1` … `REQ-dash-7`):

- REQ-dash-1 — **not covered** by an automated test (the foreground loop and `--once` behaviour are untested).
- REQ-dashboard-2 — partially covered: the pure helpers are pinned (`testTaskConfigLoadsAndExpandsHome`, `testParseScorecardKeepsTeamModelsOnly`, `testParseRecallKeepsFirstUncachedRun`, `testHistoryKeepsThreeHoursAndAtMost180Points`), but the collectors (`DashboardCollector.collect`, `agents()`, `downloads()`, `piTask()`, `github()`, `comfyUp()`) have no automated test.
- REQ-dash-3 — covered by `testDownloadRateAndETA`, `testDownloadStatusReadsOnlyTheLastRun`, `testRateWindowKeepsFifteenMinutesAndUsesTheOldestAsBaseline`.
- REQ-dash-4 — covered by `testFullPageRendersFromAnEmptySnapshot`, `testRendererPiecesNeverRelyOnColorAlone`, `testDownloadPercentIsCappedAndDoneIsFull`.
- REQ-dashboard-5 — covered by `testModelKeyFromAgentName` (renamed from REQ-dash-5).
- REQ-dash-6 — **not covered** (the rebuild-when-stale + open behaviour has no automated test).
- REQ-dash-7 — **not covered** (LaunchAgent install/uninstall has no automated test).

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `swift run tob dashboard run --once --data-dir /tmp/tob-dash-test` → writes `index.html` + `state.json`, prints `Wrote /tmp/tob-dash-test/index.html`, exits 0 (REQ-dash-1).
- [ ] Open the page in a browser → KPI cards, team diagram, downloads, task card, recall table, scorecard, Now/Next/Done, GitHub card (REQ-dashboard-2, REQ-dash-4).
- [ ] Agent-task card with a real `task.json` in the data dir → commits after `base`, uncommitted count, current step (REQ-dashboard-2).
- [ ] oMLX server down → page still renders; oMLX KPI shows `✕ down`, no `nan`/`inf` (REQ-dash-4).
- [ ] `swift run tob dashboard open` → fresh page (< 3 min) opens without rebuild; stale page rebuilds first (REQ-dash-6).
- [ ] `swift run tob dashboard install` → LaunchAgent bootstrapped, log grows; `install --binary /nonexistent` exits non-zero (REQ-dash-7).
- [ ] `swift run tob dashboard uninstall` → agent gone, plist removed, page and data dir stay (REQ-dash-7).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-dash-1 — no automated test and no executed manual QA flow for the run loop / `--once` exit behaviour.
- REQ-dash-6 — no automated test and no executed manual QA flow for the stale-page rebuild + open behaviour.
- REQ-dash-7 — no automated test; the manual flows above are checklist items not yet executed in this session.
- REQ-dashboard-2 — the collector layer (`DashboardCollector.collect` and its source-specific sub-readers) has no automated test; only the pure helpers are pinned.
