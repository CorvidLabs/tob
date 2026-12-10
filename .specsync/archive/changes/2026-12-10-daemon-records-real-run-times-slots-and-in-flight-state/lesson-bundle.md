# Lesson bundle: daemon-records-real-run-times-slots-and-in-flight-state

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Daemon-records-real-run-times-slots-and-in-flight-state
- **Kind**: Feature
- **Specs**: daemon
- **Paths**: Sources/TobKit/Daemon.swift, Tests/TobKitTests/DaemonTests.swift, specs/daemon/requirements.md
- **Acceptance**: lastRuns stamps the real finish time (two jobs in one tick read apart, not identical); each run records its schedule slot and the already-done check compares slots (a catch-up finishing before its slot does not double-fire); an in-flight job renders 'running since <time>' + outcome 'running' in the status table, never a false 'never'; old state files without slots keep working

## Evidence

- Verification commit: `86428d1431c4f928ec6fb2038037797e6bddc738`
- Base commit: `4fe3837b3874a7dfcff45742eab61949887192a8`
- Verified by: `specsync check --spec daemon`

## From the change's context.md

# Context

The 2026-12-10 facts roll-up (q-3 finding 1, root-caused by the Qwen4
investigation, /tmp/q3-flags/REPORT.md): the daemon's 21:30 tick ran both
jobs; the roll-up at 21:57 read morning-facts as "never" (state saved only
after each job), and every job in a tick was stamped with the tick's START
time — morning-facts finishing 21:58 was recorded 21:30:43. The identical
stamps also let a catch-up that finishes before its own slot double-fire at
the next tick.

## From the change's testing.md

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

## Where these lessons go

- `specs/daemon/context.md`
