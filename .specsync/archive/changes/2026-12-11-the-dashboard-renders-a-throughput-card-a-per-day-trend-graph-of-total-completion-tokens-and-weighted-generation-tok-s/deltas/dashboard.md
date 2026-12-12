# dashboard delta

Quest q-13-2 (q17). `tob omlx usage` (REQ-omlx-10, shipped in PR #130) already
records one JSON row per (day, model) in the usage history file `daily.jsonl`
under the tob data directory. Nothing reads that history back yet, so the
dashboard's throughput picture stops at "today". This delta adds a throughput
card to the rendered page: one point per recorded day, and a rule for what the
day's speed means when several models shared it.

**Why this is one new requirement and not a modification of REQ-dash-2 and
REQ-dash-4.** A delta in this module may only name requirements of the shape
`REQ-dashboard-<number>` (SpecSync's delta check refuses `REQ-dash-2`, the
legacy ID family this module's older requirements carry), so the legacy
requirements' text cannot be re-issued here. REQ-dashboard-4 therefore owns both
ends of the new feature — the collected source and the rendered card — and
states that it extends REQ-dash-2's source list and REQ-dash-4's card list
without changing any clause of either. Nothing in `specs/dashboard/requirements.md`
is edited by hand.

Two decisions are raised for the human at the scope gate rather than settled
here, and are named in the change's `plan.md`:

1. **Whose models count.** Every recorded model on the machine counts toward a
   day, not only the seated roster's — the card reports the machine's throughput.
   The alternative (roster-only) would hide the interns' days and every retired
   model's history, and would make the trend jump when a seat changes.
2. **The window.** The newest 14 recorded days, oldest dropped. The card is on a
   page that rebuilds every minute, so an unbounded list would grow without
   limit; 14 is the smallest window that shows a weekday/weekend shape.

## Added

### REQUIREMENT REQ-dashboard-4

**The dashboard SHALL render a "Throughput" card from the daily usage history
(`tob omlx usage`, REQ-omlx-10): one point per recorded day, carrying the day's
total completion tokens and the day's weighted average generation speed.** This
requirement extends the page's collected sources (REQ-dash-2) and the page's
card list (REQ-dash-4); it changes no clause of either.

**Collection.** The collect pass SHALL read the usage history file
`daily.jsonl` under the tob data directory — the file `tob omlx usage` writes,
with `$TOB_USAGE` overriding the directory the same way it overrides the
recorder's — through the recorder's own tolerant read
(`OmlxUsageHistory.read(at:)`, which counts unreadable lines instead of dropping
them), and SHALL collapse the rows into one point per recorded day. The read
happens in the same collect pass and adds no network call. A missing file, an
empty file, or a file with no readable row SHALL be no days: never an error,
never a failed build, and never an invented number (REQ-dash-2's
optional-everything rule).

**The day's numbers.** A day's total completion tokens SHALL be the sum of that
day's rows' `completion_tokens`. The day's weighted average generation speed
SHALL be that day's summed `completion_tokens` divided by that day's summed
`generation_seconds`, over every recorded model of that day — never the mean of
the models' own `generation_tps` values, which would weight a 20-second intern
row the same as a 70-minute orchestrator row. A day whose generation seconds sum
to zero SHALL render `0` tok/s, never `nan` or `inf` (REQ-dash-4). Every
recorded model on the machine SHALL count toward the day; the card is the
machine's throughput, not the roster's, and a row whose model is not seated
SHALL still count.

**The card.** The card SHALL show the newest 14 recorded days, oldest dropped
and oldest first, with each day's short date label, both series' numbers as
text, and a hover title per point carrying the full date, both numbers and the
number of models that made the day. A single recorded day SHALL render as the
card's last-value line rather than a graph. With no recorded day the card SHALL
be absent from the page — not empty, and not an error. The card SHALL add no new
page asset or script: it reuses the page's existing inline CSS and SVG
vocabulary, states its weighting rule in a caption, and conveys nothing by color
alone (REQ-dash-4).

Acceptance Criteria:
- Two days of rows render two points, oldest first, and the token point equals that day's summed `completion_tokens` across its models.
- The speed point equals summed `completion_tokens` / summed `generation_seconds` for the day, pinned against a fixture where the mean of the models' `generation_tps` would give a different number.
- A day whose generation seconds sum to 0 renders `0` tok/s, and no rendered page contains `nan` or `inf`.
- More days than the window renders only the newest 14, oldest dropped.
- A missing file, an empty file and a file of unreadable lines each yield no card and a page that still renders from `<!doctype html>`; the collector's lenient read is pinned directly, not only through the pure helper.
- A row whose model is not on the roster still counts toward its day.
- The empty-snapshot pin (`testFullPageRendersFromAnEmptySnapshot`) passes unchanged, and a page built from a snapshot that carries days contains the throughput card.
