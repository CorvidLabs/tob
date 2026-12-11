---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: tasks
---

# Tasks

1. **Red first** (done — the test file failed to compile with `cannot find 'dashboardUsageTrend' in scope`). — `Tests/TobKitTests/DashboardTests.swift`: the aggregation pins
   (two days, weighting, zero seconds, window) before the type exists.
2. **Aggregation and card** (done — `Sources/TobKit/DashboardUsageTrend.swift`, 165 lines after the review fixes). — `Sources/TobKit/DashboardUsageTrend.swift`:
   `DashboardUsageDay`, `dashboardUsageTrend(_:limit:)`,
   `dashboardUsageDayLabel(_:)`, `dashboardUsageSeries`, `dashboardUsageTrendCard(_:)`.
   (The draft named `dashboardUsageDayEpoch(_:)`; no such function was ever written — the shipped
   helper for the axis and the hover title is `dashboardUsageDayLabel(_:)`.)
3. **Wire the page** (done — 11 lines added, 1 removed, across four hunks; `Dashboard.swift` is
   790 of 800, ten lines of headroom). — `Sources/TobKit/Dashboard.swift`: the snapshot field, the
   tolerant read in `collect`, the card in `html()` after "oMLX today", and the first row's
   conditional four-track grid (the base `.r1` CSS is unchanged, so the empty page keeps its
   pre-change layout).
4. **Real-path test** (done — the collector read over a temp file, plus `tob dashboard run --once` against three-day, one-day and empty fixtures, screenshotted in headless Chrome). — the collector's read against a temp `daily.jsonl`:
   missing file, empty file, unreadable lines, a non-roster model, and the
   rendered page with and without days.
5. **Docs and records** (done — changelog entry, the spec's file list, this change's artifacts, and
   the cases file, which **moved** after the draft was written). — `changelog.d/2026-12-11-dashboard-throughput-card.md`,
   the `specs/dashboard/dashboard.spec.md` file list, `deltas/dashboard.md`, and
   this change's artifacts.

   The cases file is `.chough/cases/dashboard.usage-trend.cases.toml`, **not** this change's folder,
   which corrects the draft's rule that it stay put until the requirement is materialized. That rule
   does not hold here: `chough cases check` was run with the requirement present only in the session's
   approved delta and passed, so the two cases were registered beside the repository's other cases and
   `chough cases run` executes them from there. Consequence the reviewer flagged and the records now
   carry: the file is in the diff but outside this change's approved `affected_paths`, so it is
   declared in the session's `files:` and named here for the human gate.

   Same item, corrected: the changelog no longer claims "each day's short date on the axis". The card
   shows the first, middle and last day; each day's full date, both numbers and its model count are in
   the hover title. REQ-dashboard-4 says "each day's short date label", which is wider than what
   shipped — closing that gap needs a requirement change and the human's gate, not this task list.
6. **Checks** (done — `swift test --filter DashboardTests` 26/0, `fledge run test` 766/1 skipped/0, `fledge run lint` clean; `fledge run fmt` does not exist in this repository). — `swift test` (full), `python3 tools/lint_limits.py`,
   `chough cases check`, then one real `tob dashboard run --once` against a
   temp data directory holding a two-day fixture, with the page opened and read
   (the render is observed, not only asserted).
