# Lesson bundle: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The dashboard renders a throughput card: a per-day trend graph of total completion tokens and weighted generation tok/s from the daily usage rows
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/DashboardUsageTrend.swift, Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift, .chough/cases/dashboard.usage-trend.cases.toml, changelog.d/2026-12-11-dashboard-throughput-card.md, specs/dashboard/requirements.md, specs/dashboard/dashboard.spec.md, specs/dashboard/history/, .specsync/changes/ (this change's records)
- **Acceptance**: Two recorded days render two points, oldest first, the token point equal to that day's summed completion_tokens across every recorded model; the speed point equals that day's summed completion_tokens divided by its summed generation_seconds (never the mean of the models' generation_tps), and a day whose seconds sum to zero renders 0 tok/s with no nan or inf anywhere on the page; only the newest 14 recorded days render; a missing, empty or wholly unreadable usage history renders no card at all and the page still builds from <!doctype html>; a row for a model that is not on the roster still counts toward its day; the existing empty-snapshot render pin passes unchanged.

## Evidence

- Verification commit: `e530b3359ecafdd04a6386e5e44b6697b152ea1c`
- Base commit: `465b9bdea5d7aff94ada9679dbbf3305e92668bf`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Quest q-13-2 (q17). `tob omlx usage` (REQ-omlx-10, PR #130, `main@d215c2f5`)
writes one JSON row per (day, model) to `daily.jsonl` under the tob data
directory, `$TOB_USAGE` overriding the directory. The live file already holds
three rows for one day (the three seated models). Nothing reads that history
back: the dashboard's throughput picture is "today" only, because it reads the
oMLX server's live usage report at collect time.

**The dispatch's premise was wrong, and this is the first thing a reader needs
to know.** The dispatch described the dashboard as "plain HTML/JS reading
state.json" in a separate bakeoff folder, with "tob-side change NOT in scope".
Measured on this machine before any edit:

- The bakeoff folder is **not a git repository** and has **no `.chough/` and no
  `.specsync/`**. It holds four data files (`downloads.json`, `notes.json`,
  `task.json`) and two **generated** files.
- `index.html` is 52 KB of server-rendered HTML with **no `<script>` at all**;
  `state.json` holds only collector carry-over (`downloadWindows`, `history`,
  `github`, `downloads`) — it is not the page's data source.
- Both are written by `tob dashboard run` (`Sources/TobKit/Dashboard.swift`,
  `DashboardRenderer.html`), which rebuilds the whole page every interval into
  that folder (REQ-dash-1).

So the throughput card cannot be added "in the dashboard repo": the renderer is
tob's Swift code, the dashboard requirements live in this checkout at
`specs/dashboard/requirements.md`, and the change is a tob-side change in the
`dashboard` module. That is the branch the dispatch's own decision tree names
("record the change in the tob checkout's specsync … if that is where dashboard
requirements live"), so it is the branch taken here. The consequence for the
human: this change edits `Sources/TobKit/Dashboard.swift`, so `swift test` and
`python3 tools/lint_limits.py` are its gates, not "checks that may not exist".

What a session picking this up mid-flight needs:

- The row type and the tolerant read already exist: `OmlxUsageRow` (the nine
  pinned keys) and `OmlxUsageHistory.read(at:)` / `.fileURL(env:home:)` in
  `Sources/TobKit/OmlxUsageHistory.swift`. No second JSONL reader.
- The page's chart vocabulary is `DashboardRenderer.barChart` and
  `sparkline`; `sparkline` is intra-day (its axis labels are `HH:mm` and "last
  N min"), so a day-granularity series needs its own small renderer rather than
  a reuse.
- `Sources/TobKit/Dashboard.swift` is 781 lines and the lint ceiling is 800 per
  file (`tools/lint_limits.py`), so the aggregation, the day renderer and the
  card markup go in a new file, and `Dashboard.swift` gains only the snapshot
  field, the collect line and the card call.
- No prior attempt was ruled out: the checkpoint held no decisions, criteria or
  bugs when this session started, and the session's own history is one `start`
  line.

## From the change's design.md

# Design

The page already owns its visual language (inline CSS, one hue, SVG charts,
`icon + label` never color alone), so this card introduces no new pattern: it is
one more card built from the same pieces. What is decided here is the layout and
what each number means.

## Where it sits

After the "oMLX today" card, which already owns "output tokens today" and
"average generation speed today". The new card is the same two questions asked
over days instead of over today, so a reader meets them in that order.

```
┌ Throughput            per day ─────────────────────────────┐
│ Completion tokens per day (thousands)                      │
│   12-10 ▇▇▇▇▇▇▇                 412K                       │
│   12-11 ▇▇▇▇▇▇▇▇▇               674K                       │
│                                                            │
│ Weighted generation speed (tok/s)                          │
│   12-10 ▇▇▇▇▇                     51                       │
│   12-11 ▇▇▇▇▇▇▇▇                  73                       │
│                                                            │
│ 2 days · tok/s = that day's tokens ÷ its generation        │
│ seconds, across every model that ran                       │
└────────────────────────────────────────────────────────────┘
   hover a point: "2026-12-11 · 674K tokens · 73 tok/s · 3 models"
```

One recorded day: the same two captions with the number and its date, no graph —
a lone dot on an axis is not a trend, and the number is what a reader wants on
day one. No days: the card is not in the page at all.

## The two series

- **Tokens** — the day's summed `completion_tokens`, printed in thousands like
  the existing "Output tokens today" chart, so the two cards read the same.
- **Speed** — the day's summed tokens over the day's summed `generation_seconds`.
  The caption states the rule in words, because the number is a weighted average
  and a reader who assumes a mean of per-model tok/s will misread it. The hover
  title carries the model count, so a day made of one intern run is visible as
  such instead of looking like a slow orchestrator.

## Legibility rules kept from REQ-dash-4

Every number is text next to its label; nothing is conveyed by color alone; all
dynamic text goes through `DashboardRenderer.esc`; the date labels are the short
`MM-dd` form with the full date in the hover title; no `nan`/`inf` can reach the
page (zero generation seconds renders `0`).

## Open for the human, not decided here

Two product choices are carried in `plan.md` and asked at the scope gate rather
than settled by the implementer: **whose models count** (every recorded model on
the machine, vs the seated roster only) and **the window** (newest 14 recorded
days). Both are one-line changes once Leif answers; neither is guessed here.

## From the change's testing.md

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

## Where these lessons go

- `specs/dashboard/context.md`
