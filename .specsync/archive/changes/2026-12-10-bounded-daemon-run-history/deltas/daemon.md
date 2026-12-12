## Added

- (none)

## Modified

### REQUIREMENT REQ-daemon-5

A daily job whose scheduled time passed while the daemon was not running SHALL run
exactly once on the next start (missed-run catch-up), using the recorded
last-run state in `~/.local/state/tob/daemon-state.json`.

Acceptance Criteria:
- A daily job whose time passed while stopped runs exactly once on the next start;
  a job already run today does not rerun.
- Clarified by live finding (q-3 facts roll-up, 2026-12-10): the recorded run time
  is the job's real finish time, never the tick's start — two jobs in one tick 28
  minutes apart read 28 minutes apart. Every run also records the schedule SLOT it
  was for, and the already-done check compares that slot (a catch-up that finishes
  before its own slot does not double-fire at the next tick).
- A job in flight is visible: the daemon writes a running marker (job → started-at)
  into the state file before the spawn and clears it after the record, and the
  status table renders "running since <time>" with outcome "running" — never a
  false "never" for work in flight.
- New (q-10): the state file SHALL also keep a bounded run HISTORY — one record
  appended per job run, oldest first, capped at 50 with the oldest dropped past the
  cap — and each record SHALL name its job, its real finish time, its outcome and
  the slot it was for. A state file with no `history` key SHALL load as an empty
  history, never as corrupt (the lenient-decode rule the `running` key already
  follows), because a corrupt state re-fires every daily job.
- New (q-10): `tob daemon status` SHALL render the five newest history records
  after the job table, each with its real finish time, job, outcome and slot. An
  empty history SHALL add no section, so a state file from before the history keeps
  the table it always had.
- New (q-10): an in-flight marker left by a dead daemon SHALL be cleared at the
  next tick with an `interrupted` log line, and SHALL record no run — neither a
  history entry nor a last-run time for a job that never finished.

## Removed

- (none)
