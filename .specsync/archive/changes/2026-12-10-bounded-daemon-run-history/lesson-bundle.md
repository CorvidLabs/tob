# Lesson bundle: bounded-daemon-run-history

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Bounded daemon run history
- **Kind**: Feature
- **Specs**: daemon
- **Paths**: Sources/TobKit/Daemon.swift, Tests/TobKitTests/DaemonTests.swift, changelog.d/2026-12-10-daemon-run-history.md
- **Acceptance**: daemon-state.json keeps up to 50 run records (job, real finish time, outcome, slot), oldest first, newest kept; a state file with no history key loads as an empty history and not as corrupt; tob daemon status prints a recent runs section with the five newest records and prints no such section when the history is empty; an interrupted in-flight marker is cleared and records no run; swift test 0 failures; tools/lint_limits.py clean.

## Evidence

- Verification commit: `8f6f8fd243450d3a0f157291e1e2248f0e42a80b`
- Base commit: `6d493fc7f9f87bf7f71efcc0e7db7d50d18f6a0b`
- Verified by: `specsync check --spec daemon`

## From the change's context.md

# Context

REQ-daemon-5 records only the newest run per job (`lastRuns`, `lastOutcomes`), so
nothing durable says what the daemon did over the last few days. The 2026-12-08
facts roll-up could not show a blank morning: the one line in `daemon.log` was all
there was, and `tob daemon status` showed a single `LAST RUN` per job.

PR #114 (q-3 finding 1) already fixed the per-tick timestamp, added the schedule
slot and the in-flight marker with its lenient decode. What is missing is the
timeline: a bounded list of run records and a status table that renders it.

Constraints: `daemon-state.json` is read by a live daemon and by the dashboard, so
a state file written before this change must still load — the repo's established
rule is a lenient decode (`DaemonState.init(from:)`, added by #114 for `running`),
never a corrupt classification, because a corrupt state re-fires every daily job.
q-10 (d), the dashboard panel, is a separate quest (q-9) and reads this state.

## From the change's testing.md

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

## Where these lessons go

- `specs/daemon/context.md`
