---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: testing
---

# Testing

## What was run (real commands, real exit codes)

- `swift test --filter DashboardTests` — **26 tests, 0 failures**, exit 0. That
  is the 18 pins the module had plus the 8 new ones below.
- `fledge run test` (the repository's lane) — **766 tests, 1 test skipped,
  0 failures in 134.1 s**, exit 0.
- `fledge run lint` → `python3 tools/lint_limits.py` — **clean**, exit 0:
  "every file under 800 lines, every function at complexity 15 or under".
  `Sources/TobKit/Dashboard.swift` is 786 lines of its 800 after the three added
  lines; the new logic is `Sources/TobKit/DashboardUsageTrend.swift` (156 lines).
- `fledge run fmt` — **no such task** in this repository (exit 1, `Unknown task
  'fmt'`; the available tasks are build/test/lint and the tob verbs). Nothing to
  run, so nothing was claimed.
- **The real page, not only the helpers** (TOB-9). Built with
  `.build/debug/tob dashboard run --once` against temp data directories pointed
  at fixture histories through `$TOB_USAGE`:
  - a three-day fixture (8 rows, 2–3 models a day) → the card renders with both
    series, `12-09 → 12-11`, `674K` tokens and `63 tok/s` for the newest day,
    and a hover title per day (`2026-12-11 · 674K tokens · 63 tok/s · 3 models`);
  - a one-day fixture → the value line and no graph (`Tokens per day · 12-11
    674K`, `Weighted speed · 12-11 63 tok/s`, "1 day · …");
  - an empty directory → **zero** occurrences of "Throughput" in the page, and
    the build still exits 0.
  Each page was rendered in headless Chrome and looked at (`--screenshot`), so
  the layout was seen, not asserted: the card sits after "oMLX today", nothing
  wraps, and the numbers read as text.

## The pins

- **Weighting, not averaging** — `testUsageTrendWeightsTokensOverGenerationSecondsNotTheMeanOfPerModelSpeeds`
  uses the live 2026-12-11 rows: 673 733 tokens / 10 648 s = 63.27 tok/s, and
  the mean of the three reported speeds is 61.0, so the two cannot be confused.
  **Mutation-checked**: dividing the day's seconds by the model count (which
  turns the quotient into a per-model mean) fails this pin at 189.8 vs 63.27,
  and also the unseated-sum pin; restoring the file makes both pass again.
- **Zero generation seconds** — `…RendersZeroTokensPerSecondWhenADayHasNoGenerationSeconds`
  asserts `0` and no `nan`/`inf` in the card. Mutation-checked too: clamping the
  seconds to 1 fails it (500 vs 0).
- **Every model counts** — `…SumsEveryRecordedModelIncludingAnUnseatedOne`.
- **Window and order** — `…KeepsTheNewestFourteenDaysAndDropsTheOldest`
  (sixteen real calendar days → fourteen, `2026-11-19` … `2026-12-02`) and
  `…OrdersDaysOldestFirstWithEachDaysTotalCompletionTokens`.
- **Degradation, three ways, through the real read** —
  `…CollectorReadsAMissingEmptyOrUnreadableHistoryAsNoDays` drives
  `DashboardCollector.usageTrend(at:)` against a temp file: no file, an empty
  file, non-row lines, and then a line in the exact shape the shipped recorder
  writes (which does decode, to 138 923 tokens and 56.0 tok/s). The old input
  still reads: no change to `OmlxUsageHistory`.
- **Render and absence** — `testTheThroughputCardRendersWhenTheSnapshotCarriesDays`
  (title, both days, the full date in a hover title, the `÷` rule caption, an
  SVG series, no `<script`, the doctype and the refresh meta) and
  `testUsageTrendCardIsAbsentFromAnEmptySnapshotPage`.
- **Old behaviour untouched** — `testFullPageRendersFromAnEmptySnapshot` and
  every other pre-existing pin pass unedited; `OmlxUsageHistoryTests` is
  untouched and green inside the full suite.