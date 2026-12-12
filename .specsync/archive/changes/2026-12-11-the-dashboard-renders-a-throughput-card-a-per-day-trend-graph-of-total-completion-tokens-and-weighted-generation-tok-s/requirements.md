---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: requirements
---

# Requirements

REQ-dashboard-4 (new, full text in `deltas/dashboard.md`): the dashboard SHALL
render a "Throughput" card from the daily usage history, one point per recorded
day, with two series — the day's total completion tokens, and the day's
**weighted** average generation speed, that day's summed `completion_tokens`
over that day's summed `generation_seconds` across every recorded model of the
day. Never the mean of the models' own `generation_tps`. Zero generation seconds
renders `0` tok/s, never `nan`/`inf`. The newest 14 recorded days, oldest
dropped, oldest first. Absent — not empty, never an error — when the history
file is missing, empty, or holds no readable row.

The requirement owns **both ends** of the feature: the collected source (the
collect pass reads `daily.jsonl` through the recorder's own tolerant read and
collapses it per day) and the rendered card. It extends REQ-dash-2's source list
and REQ-dash-4's card list **without changing a clause of either**, because a
delta in this module may only name `REQ-dashboard-<number>`: SpecSync's delta
check refuses the legacy `REQ-dash-<number>` IDs those older requirements carry,
so their text cannot be re-issued here and nothing in
`specs/dashboard/requirements.md` is edited by hand. That ID-shape split is
recorded for the librarian, not worked around.

Nothing else changes: `tob omlx usage` and its row schema (REQ-omlx-10), the
other eleven collectors, the node diagram, the recall and scorecard cards, and
every command's behaviour keep their current text and behaviour. No secret
reaches the page, `state.json` or the log (TOB-4); no new network call and no
new external asset (TOB-5, REQ-dash-4's self-contained page).

Acceptance Criteria:
- Two days of rows give two points, oldest first, the token point equal to that day's summed completion tokens.
- The speed point is tokens ÷ generation seconds for the day, pinned where the mean of the models' `generation_tps` differs.
- A day with zero generation seconds renders `0` tok/s; no rendered page contains `nan` or `inf`.
- Fifteen recorded days render the newest 14 only.
- A missing file, an empty file, and a file of unreadable lines each render no card and still build the page from `<!doctype html>`.
- A row for a model that is not on the roster still counts toward its day.
- The empty-snapshot pin (`testFullPageRendersFromAnEmptySnapshot`) still passes unchanged.
