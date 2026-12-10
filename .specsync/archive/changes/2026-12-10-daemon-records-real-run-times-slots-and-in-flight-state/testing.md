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
