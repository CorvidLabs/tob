---
change: bounded-daemon-run-history
artifact: context
---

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
