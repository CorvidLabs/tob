# Delta - daemon

## Modified

### REQUIREMENT REQ-daemon-5

A daily job whose scheduled time passed while the daemon was not running SHALL run exactly once on the next start (missed-run catch-up), using the recorded
last-run state in `~/.local/state/tob/daemon-state.json`.

Acceptance Criteria:
- A daily job whose time passed while stopped runs exactly once on the next start; a job already run today does not rerun.
- Clarified by live finding (q-3 facts roll-up, 2026-12-10): the recorded run time is the job's real finish time, never the tick's start — two jobs in one tick 28 minutes apart read 28 minutes apart. Every run also records the schedule SLOT it was for, and the already-done check compares that slot (a catch-up that finishes before its own slot does not double-fire at the next tick).
- A job in flight is visible: the daemon writes a running marker (job → started-at) into the state file before the spawn and clears it after the record, and the status table renders "running since <time>" with outcome "running" — never a false "never" for work in flight.
