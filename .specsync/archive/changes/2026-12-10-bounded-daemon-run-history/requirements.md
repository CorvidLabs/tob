---
change: bounded-daemon-run-history
artifact: requirements
---

# Requirements

- `DaemonState` SHALL keep a bounded run history: one `DaemonRunRecord` appended
  per job run, oldest first, capped at 50 with the oldest dropped past the cap.
- A record in the history SHALL name its job, its real finish time, its outcome
  and the schedule slot it was for.
- A state file with no `history` key SHALL load as an empty history, never as
  corrupt (the #114 lenient-decode rule).
- `tob daemon status` SHALL render the five newest history records after the job
  table, with real times and outcomes. An empty history SHALL add no section.
- An in-flight marker left by a dead daemon SHALL be cleared at the next tick with
  an `interrupted` log line, and SHALL record no run.
