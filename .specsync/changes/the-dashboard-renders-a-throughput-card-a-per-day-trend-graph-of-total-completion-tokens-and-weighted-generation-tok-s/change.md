---
id: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
state: verifying
type: feature
base_commit: 465b9bdea5d7aff94ada9679dbbf3305e92668bf
---

# The dashboard renders a throughput card: a per-day trend graph of total completion tokens and weighted generation tok/s from the daily usage rows

## Intent

The dashboard renders a throughput card: a per-day trend graph of total completion tokens and weighted generation tok/s from the daily usage rows

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- Two recorded days render two points, oldest first, the token point equal to that day's summed completion_tokens across every recorded model; the speed point equals that day's summed completion_tokens divided by its summed generation_seconds (never the mean of the models' generation_tps), and a day whose seconds sum to zero renders 0 tok/s with no nan or inf anywhere on the page; only the newest 14 recorded days render; a missing, empty or wholly unreadable usage history renders no card at all and the page still builds from <!doctype html>; a row for a model that is not on the roster still counts toward its day; the existing empty-snapshot render pin passes unchanged.

## No-spec Rationale

Not applicable
