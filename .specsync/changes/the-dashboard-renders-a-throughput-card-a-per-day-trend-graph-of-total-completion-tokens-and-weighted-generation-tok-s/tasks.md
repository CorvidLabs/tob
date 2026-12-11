---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: tasks
---

# Tasks

1. **Red first** (done — the test file failed to compile with `cannot find 'dashboardUsageTrend' in scope`). — `Tests/TobKitTests/DashboardTests.swift`: the aggregation pins
   (two days, weighting, zero seconds, window) before the type exists.
2. **Aggregation and card** (done — `Sources/TobKit/DashboardUsageTrend.swift`, 156 lines). — `Sources/TobKit/DashboardUsageTrend.swift`:
   `DashboardUsageDay`, `dashboardUsageTrend(_:limit:)`,
   `dashboardUsageDayEpoch(_:)`, `dashboardUsageTrendCard(_:)`.
3. **Wire the page** (done — 5 lines; `Dashboard.swift` is 786 of 800). — `Sources/TobKit/Dashboard.swift`: the snapshot field, the
   tolerant read in `collect`, the card in `html()` after "oMLX today".
4. **Real-path test** (done — the collector read over a temp file, plus `tob dashboard run --once` against three-day, one-day and empty fixtures, screenshotted in headless Chrome). — the collector's read against a temp `daily.jsonl`:
   missing file, empty file, unreadable lines, a non-roster model, and the
   rendered page with and without days.
5. **Docs and records** (done — changelog entry, the spec's file list, this change's artifacts). — `changelog.d/2026-12-11-dashboard-throughput-card.md`,
   the `specs/dashboard/dashboard.spec.md` file list, `deltas/dashboard.md`, and
   this change's artifacts. The cases file
   (`dashboard.usage-trend.cases.toml`) stays in this change's folder, not in
   `.chough/cases/`, until the requirement exists natively (the same rule the
   omlx usage change recorded): `chough cases check` refuses a case that links a
   requirement the approved delta has not materialized yet.
6. **Checks** (done — `swift test --filter DashboardTests` 26/0, `fledge run test` 766/1 skipped/0, `fledge run lint` clean; `fledge run fmt` does not exist in this repository). — `swift test` (full), `python3 tools/lint_limits.py`,
   `chough cases check`, then one real `tob dashboard run --once` against a
   temp data directory holding a two-day fixture, with the page opened and read
   (the render is observed, not only asserted).
