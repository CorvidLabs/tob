# Changelog — the dashboard's throughput card: tokens and weighted tok/s per recorded day

- **Added (dashboard)**: the page grows a **Throughput** card beside "oMLX today"
  (REQ-dashboard-4, quest q-13-2). It reads back the daily usage history
  `tob omlx usage` already records (REQ-omlx-10) and plots one point per
  recorded day: that day's **total completion tokens** across every model, and
  that day's **weighted average generation speed** — the day's summed
  `completion_tokens` over its summed `generation_seconds`. The weighting is the
  point: averaging the models' own `generation_tps` would let a 20-second intern
  row outvote a 70-minute orchestrator row. On the live 2026-12-11 rows the mean
  is 61.0 tok/s and the truth is 63.3.
- **Details**: the newest 14 recorded days, oldest first; the axis names the
  **first, middle and last** day, and every day's full date, both numbers and the
  model count are in the hover title; the caption states the rule in words. A
  single recorded day renders as the value line with no graph. Every number is
  text — nothing is conveyed by color alone — and a day with no generation
  seconds is `0` tok/s, never `nan`.
  The card reuses the page's existing inline CSS and SVG classes: no new asset,
  no script, no new network call.
- **Degrades like every other source**: a missing, empty or unreadable history
  file means **no card at all**, never an error and never a failed build
  (REQ-dash-2). Verified end to end: `tob dashboard run --once` against a
  three-day fixture, a one-day fixture and an empty directory.
- **Where the code lives**: `Sources/TobKit/DashboardUsageTrend.swift` owns the
  aggregation, the day renderer and the card; `Sources/TobKit/Dashboard.swift`
  gained the snapshot field, the collect read, the card call and the first row's
  conditional four-track grid (11 lines added, 1 removed), and stays under the
  repository's 800-line file ceiling at 790. Eight new pins in `DashboardTests`
  (26 in the suite, up from 18); the weighting pin was mutation-checked.
