---
change: daemon-records-real-run-times-slots-and-in-flight-state
artifact: testing
---

# Testing

- testSlotRecordedBeforeItsSlotDoesNotDoubleFire: old state (no slot)
  double-fires at the slot; slot-recorded state does not — the bug pinned
  both ways.
- testSlotExactlyAtTheSlotIsDone.
- testStatusTableShowsRunningSinceForAnInFlightJob.
- The two former tick-start pins updated: the record is the real finish
  time, and the slot recorded equals the schedule slot.
- Suite 607/0/1 (this branch, off main); lint clean except the pre-existing
  main EvidenceLedger 872-line flag (fixed on round-4-fixes / PR #112).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-daemon-5 | In-tree at this branch head (4fe3837b3874a7dfcff45742eab61949887192a8): all four pins above pass in DaemonTests. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 607 tests, with 1 test skipped and 0 failures (0 unexpected) in 97.681 (97.723) seconds`
- Exit code: 0
- Commit SHA at recording: 4fe3837b3874a7dfcff45742eab61949887192a8
- Lint: clean for every file this change touches.


## Re-recorded after the rebase (2026-12-10, corvid-agent PR-#114 review finding 5)

- The branch was rebased onto current main (the original base 4fe3837b was
  stale pre-#99 history; the rebase dropped the materialized spec amendment
  — both re-added at this head).
- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 657 tests, with 1 test skipped and 0 failures (0 unexpected) in 129.700 (129.747) seconds`
- Exit code: 0
- Commit SHA at recording: 901602b5c895dfa52f550c248130e7d6e4b8bd29
- Lint: clean.
- New pins at this head: testStateFromBeforeRunningMarkersStillLoads,
  testStaleRunningMarkerIsClearedAndLoggedAtNextTick,
  testOutcomeColumnSaysRunningWhileMarkerPresent (review findings 1/3/4).

- Follow-up at head 17cc4931b667976a592def11638461a5833cc0c5: `Executed 660 tests, with 1 test skipped and 0 failures (0 unexpected) in 133.157 (133.210) seconds` — exit 0, lint clean (includes the watchdog fix and the review's small fixes).
