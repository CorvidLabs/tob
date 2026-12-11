---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: research
---

# Research

- **Where the page really comes from (measured, not assumed).** The bakeoff
  dashboard folder holds four hand-written data files and two generated ones.
  `index.html` (52 KB) contains no `<script>` tag; `state.json` holds only
  `downloadWindows`, `history`, `github` and `downloads` — collector carry-over,
  not page data. Both are written by `tob dashboard run` →
  `DashboardRenderer.html` (REQ-dash-1, REQ-dash-4). The folder is not a git
  repository and has no `.chough/` or `.specsync/`. The dispatch's "plain
  HTML/JS reading state.json" therefore does not describe this page, and the
  card has to be added in `Sources/TobKit/Dashboard.swift`.
- **The data already exists.** `Sources/TobKit/OmlxUsageHistory.swift` (PR #130)
  has `OmlxUsageRow` with exactly the nine pinned keys — `date`, `model`,
  `requests`, `completionTokens`, `promptTokens`, `totalTokens`,
  `generationTps`, `generationSeconds`, `cacheEfficiency` — plus
  `read(at:) -> (rows, skipped)` which counts unreadable lines instead of
  dropping them, and `fileURL(env:home:)` with the `$TOB_USAGE` override. The
  live file holds three rows for one day (GLM 501 requests / 138 923 completion
  tokens / 2480 s; Qwen4 533 / 409 420 / 4344 s; Ternary-Bonsai 121 / 125 390 /
  3824 s). Nothing in tob reads it back yet: `grep -rn "OmlxUsageHistory"
  Sources/tob Sources/TobKit` shows only the recorder and its tests.
- **Weighted average vs mean.** The row already carries a per-model
  `generation_tps`, so the tempting implementation is `average(rows.generationTps)`.
  That is wrong for a day: with the live numbers the mean of the three is 61.0
  tok/s while tokens ÷ seconds is (138 923 + 409 420 + 125 390) / (2480 + 4344 +
  3824) = 673 733 / 10 648 = 63.3 tok/s. The gap grows with unequal run lengths —
  a 20-second intern row would outvote a 70-minute orchestrator row. The
  requirement pins the quotient, and the test fixture is built so the two differ.
- **Chart vocabulary available.** `DashboardRenderer.barChart` renders labelled
  horizontal bars (used for "output tokens today" and "generation tok/s");
  `sparkline` renders a time series but hard-codes an `HH:mm` axis and "last N
  min", so it is intra-day only. A day-granularity series therefore gets its own
  small renderer in the new file rather than a overload of `sparkline`, which
  would have changed a pinned helper's behaviour for every existing caller.
- **Why a new file.** `tools/lint_limits.py` caps every file at 800 lines and
  every function at complexity 15; `Sources/TobKit/Dashboard.swift` is 781 lines
  today and is not exempt (only `Tests/` and the generated `Surface.swift` are).
  Aggregation + renderer + card markup in place would breach the ceiling, so the
  new logic is a new file and `Dashboard.swift` gains the snapshot field, the
  collect line and the card call.
- **Degrading sources, the house pattern.** Every collector is a `try?`/`?? []`
  guard and REQ-dash-2 pins "a missing file, tool, or service yields an empty
  section, never a failed build"; `testFullPageRendersFromAnEmptySnapshot` is the
  existing regression for it. The daemon-runs panel (REQ-dashboard-2) is the
  closest precedent for a card that reads a JSON state file leniently and
  disappears when there is nothing to show — this card follows it, including the
  "reads a pre-history and a missing file as no data" pin.
- **Prior art consulted, not copied.** The daemon-runs collector and panel for
  the lenient-read-plus-hidden-card shape; `OmlxUsageHistory` for the read; the
  `barChart`/`sparkline` pair for the chart markup. No mock server and no live
  server in tests: the repo's pattern is temp files and pure helpers (TOB-9 still
  requires the real render and the real collector read to be pinned).
