---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: plan
---

# Plan

## Approach

One new file holds all the new logic; `Dashboard.swift` gains three small lines.
The aggregation is a pure function over the rows the recorder already produces,
so it is testable without a server, a browser or the live file.

1. **`Sources/TobKit/DashboardUsageTrend.swift` (new).**
   - `DashboardUsageDay` — `date` (`yyyy-MM-dd`), `completionTokens`,
     `generationSeconds`, `weightedTps`, `models` (how many rows made the day).
   - `dashboardUsageTrend(_ rows: [OmlxUsageRow], limit: Int = 14) ->
     [DashboardUsageDay]` — group by `date`, sum `completionTokens` and
     `generationSeconds`, `weightedTps = seconds > 0 ? tokens / seconds : 0`,
     sort by date ascending, keep the newest `limit`. Pure, no clock, no file.
   - `dashboardUsageDayLabel(_:)` — `yyyy-MM-dd` as the page's short `MM-dd`
     label. (The plan first named a date→epoch helper for the x axis; the build
     spaces recorded days evenly and puts the real date in the hover title and
     the span in the head line, so no epoch conversion is needed and none was
     added.)
   - `dashboardUsageTrendCard(_ days: [DashboardUsageDay]) -> String` — the card
     markup, or `""` for no days. Two day-granularity series (tokens, tok/s)
     drawn with the page's existing SVG classes, a `<title>` per point carrying
     the full date, both numbers and the model count, and a one-line caption
     naming the rule ("tok/s = tokens ÷ generation seconds, all models"). One
     day renders as the last-value line, not a graph. No new CSS.
2. **`Sources/TobKit/Dashboard.swift`.** `DashboardSnapshot` gains
   `usageTrend: [DashboardUsageDay] = []`; `DashboardCollector.collect` sets it
   from `usageTrend(at:)`, the lenient read in the new file, over
   `OmlxUsageHistory.fileURL(env:home:)`; `html()` interpolates
   `dashboardUsageTrendCard(s.usageTrend)` after the "oMLX today" card and the
   `.r1` grid takes a fourth, narrower column for it. Five added lines, which
   keeps the file under the 800-line lint ceiling (786 of 800 after the change).
3. **Tests** in `Tests/TobKitTests/DashboardTests.swift` beside the daemon-run
   pins, including one that drives the collector's read against a temp file (the
   real path, per TOB-9) and the unchanged empty-snapshot pin.
4. **Docs** — the `changelog.d` entry, and the `specs/dashboard/dashboard.spec.md`
   file list gains the new source file.

## Out of scope

- Reading the history anywhere else: no `tob omlx usage --show`, no trend
  command, no pruning of old days. This change only renders.
- Any change to `tob omlx usage` itself, its row schema, or the oMLX client.
  The recorder is consumed as it ships.
- No daemon job, no scheduling, no new endpoint, no new page asset or script.
- Per-model throughput over days (the card is per day, all models), prompt-token
  and cache-efficiency trends, and any state.json carry-over: the card reads the
  history file on every rebuild like the recall and scorecard cards do.
- The oMLX server, and the bakeoff folder's data files, which are not inputs.

## Steps

1. Red first: add the trend pins to `Tests/TobKitTests/DashboardTests.swift`
   (`DashboardUsageDay` / `dashboardUsageTrend` do not exist yet, so the file
   fails to compile — that is the red).
2. Add `Sources/TobKit/DashboardUsageTrend.swift`: the day type, the pure
   aggregation, the date→epoch helper and the card renderer. Re-run the filter.
3. Wire the snapshot field, the collect read and the card into `html()`.
4. Add the collector read pin against a temp `daily.jsonl` (missing, empty,
   unreadable lines, one non-roster model) and the empty-snapshot regression.
5. Mutation-check the weighting pin: make the aggregation average
   `generation_tps` instead of dividing the sums and confirm the pin fails, then
   restore.
6. `changelog.d`, the spec file list, `swift test`, `python3 tools/lint_limits.py`,
   `chough cases check`.

## Risks

- **Whose models count (for the human).** Every recorded model counts, not only
  the roster's. The alternative would hide the interns' and retired models' days
  and make the trend jump when a seat changes; the cost is that a benchmark run
  of an unseated model moves the card. Raised here, not decided here.
- **The window (for the human).** Newest 14 recorded days. Unbounded would grow
  the page forever; 14 is the smallest window that shows a weekly shape. The
  number is one argument in `dashboardUsageTrend`, so changing it later is cheap.
- **One day of data today.** The live history holds a single day, so the graph
  path cannot be observed on this machine until a second day is recorded. The
  two-day case is pinned by the fixture instead, and the one-day case renders as
  the last-value line so the page is never a lone dot with no number.
- **Rows a future recorder writes that this one does not know.** The read is the
  recorder's tolerant read, so a malformed line is counted, not fatal; a *valid*
  row with zero `generation_seconds` (a model that served no tokens) is a real
  case and is pinned as `0` tok/s, never `nan`.
- **File growth.** `daily.jsonl` is read whole on every 60-s rebuild. At one row
  per (day, model) that is ~1 KB/day; no pruning is added here, and the risk is
  named rather than hidden.

## Constraints consulted

- TOB-1, TOB-9 (hi/tob.md): the page is read at a glance and its numbers are
  text, never color alone; the tests drive the collector's real read and the
  real render, not only the pure helper.
- TOB-4, TOB-5: no key or token reaches the page or the log; the card adds no
  network call and no external asset.
- REQ-dash-1 / REQ-dash-2: the page is rebuilt by `tob dashboard run` and every
  source is optional — the new one degrades to no card.
- REQ-dash-4: self-contained page, no `nan`/`inf`, everything escaped, icon +
  label rather than color.
- REQ-omlx-10: the row schema and the tolerant read are reused, not reimplemented.
- `tools/lint_limits.py`: 800 lines per file, complexity 15 per function — the
  reason the new logic is a new file.
