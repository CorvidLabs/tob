# Changelog — bounded daemon run history (q-10, q-3 follow-up)

- **Added**: `daemon-state.json` keeps a bounded run history. `DaemonState` gains
  `history: [DaemonRunRecord]`, one record appended per job run, oldest first,
  capped at 50 with the oldest dropped past the cap (`DaemonState.historyCap`,
  `DaemonState.record(_:)`). Each record names its job — the new optional
  `DaemonRunRecord.job` — with its real finish time, outcome and schedule slot, so
  the last few days are recoverable instead of only the newest run per job.
- **Added**: `tob daemon status` renders the five newest records after the job
  table:

  ```
  recent runs (last 2 of 2):
    2026-12-10T14:30:27Z  morning-hygiene  error slot 2026-12-10T14:30:00Z
    2026-12-10T15:00:11Z  morning-facts  error slot 2026-12-10T15:00:00Z
  ```

  An empty history adds no section, so a state file written before this change
  keeps the table it always had.
- **Kept readable**: a state file with no `history` key decodes as an empty
  history rather than classifying corrupt — the lenient-decode rule #114 added for
  the `running` key, followed again here, because a corrupt state re-fires every
  daily job.
- **Hardened**: the stale in-flight marker pin now also asserts that an
  `interrupted` marker records no run — no history entry and no last-run time for
  a job that never finished.
