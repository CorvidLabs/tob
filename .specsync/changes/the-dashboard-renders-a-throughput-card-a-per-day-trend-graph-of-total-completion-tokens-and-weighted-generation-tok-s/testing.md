---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: testing
---

# Testing

Nothing has run yet: the change is a draft held at its scope gate, so there is
no implementation and no evidence. This file is the plan the build and test
stages fill in with real commands and their real exit codes.

## What will be run

- `swift test --filter DashboardTests` after each step, then the full `swift test`
  before the review gate. The pre-change suite is the baseline; the new pins are
  counted against it, never folded into it silently.
- `python3 tools/lint_limits.py` — the file ceiling is why the new logic is a new
  file (`Sources/TobKit/Dashboard.swift` is 781 of the 800 allowed lines today).
- `chough cases check`.
- One real build of the page: `tob dashboard run --once` with a data directory
  pointed at a two-day fixture, then read the emitted `index.html` for the card,
  its two series and its absence in the empty case (TOB-9: the render is observed
  through the command, not only through the pure helpers).

## Pins the dispatch and the requirement name

- **Weighting, not averaging.** A fixture where the mean of the models'
  `generation_tps` differs from tokens ÷ seconds. The mean is the wrong answer;
  the pin asserts the quotient. Mutation-checked by averaging in the code and
  watching the pin fail.
- **Zero generation seconds** renders `0` tok/s and no `nan`/`inf` anywhere in the
  rendered page.
- **Window.** Fifteen recorded days render fourteen, the oldest dropped.
- **Order and sum.** Two days render oldest first; the token point equals that
  day's summed `completion_tokens`.
- **Degradation, three ways.** Missing file, empty file, and a file whose lines
  are all unreadable each yield no card and a page that still starts
  `<!doctype html>`. The collector's read is driven directly against a temp file,
  so the tolerant path is tested where it really runs.
- **Old input still reads.** `OmlxUsageHistory.read(at:)` is unchanged; the pins
  that cover it keep passing, and a `daily.jsonl` written by the shipped
  recorder (the nine keys, snake_case) decodes into days without a new reader.
- **The empty-snapshot pin is untouched** and still passes: no days means no card,
  so `testFullPageRendersFromAnEmptySnapshot` needs no edit.
