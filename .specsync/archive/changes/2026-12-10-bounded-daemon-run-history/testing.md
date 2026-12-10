---
change: bounded-daemon-run-history
artifact: testing
---

# Testing

Five new cases in `Tests/TobKitTests/DaemonTests.swift` (36 → 41 in that file):

- `testRunHistoryAppendsOneRecordPerRunOldestFirst`: two days of runs append one
  record each, oldest first, each naming `notion-delta`, keeping its own outcome
  (`done`, then `blocked`), and carrying the 10:00 slot rather than the 10:05 wall
  clock.
- `testRunHistoryIsCappedAtFiftyKeepingTheNewest`: 60 appends leave exactly 50,
  the ten oldest dropped, the newest kept.
- `testStateFromBeforeRunHistoryStillLoads`: a state file with no `history` key
  loads as an empty history, not corrupt, and its `lastOutcomes` still decode.
- `testRunHistoryRoundTripsThroughTheStateFile`: job, outcome and slot survive a
  write/read.
- `testStatusTableRendersRecentRunsWithRealTimes`: no history adds no section;
  two records render as a `recent runs` block with the real finish time, job,
  outcome and slot, oldest first.

Strengthened existing pin (q-10 (c)): `testStaleRunningMarkerIsClearedAndLoggedAt
NextTick` now also asserts the interrupted marker records no history entry and no
last run — the crashed-restart case it already simulated.

Real path (TOB-9), not only helpers:

- `tob daemon status` against the live `~/.local/state/tob/daemon-state.json`
  (written before this change) renders the job table unchanged — the lenient
  decode on the real entry point.
- Against a seeded state in a temp config home:

```
JOB                 SEAT              SCHEDULE      LAST RUN              OUTCOME
morning-facts       librarian         daily@08:00   2026-12-10T15:00:11Z  error

recent runs (last 2 of 2):
  2026-12-10T14:30:27Z  morning-hygiene  error slot 2026-12-10T14:30:00Z
  2026-12-10T15:00:11Z  morning-facts  error slot 2026-12-10T15:00:00Z
```

Whole suite: `swift test` → 688 tests, 1 skipped, 0 failures (683 before; +5).
Lint: `python3 tools/lint_limits.py` → clean.
