---
date: 2026-12-05
---
`tob daemon` (TOB-11): the resident process that owns scheduled jobs and
drives seats through the harness trait. Jobs are config (`[daemon]` +
`[[daemon.jobs]]` in the seats file), not scripts: name, seat, `daily@HH:MM`,
cwd, task. `tob daemon` runs the resident loop; `--once` evaluates due jobs
once; `status` prints the job table with last results. REQ-core-1's exact
subcommand list gains `daemon`.

Guarantees (REQ-daemon-1..7): atomic PID-checked single-instance
lock with tick refresh, 24h stale reclaim, and own-PID-only release; slot-based
missed-run catch-up (exactly once per slot, never twice); fail-before-spawn
validation of every job and seat with one plain message per problem; one log
line per run — timestamp, job, seat, schedule, outcome, fixed reason class —
never task text, cwd, seat output, or secrets; corrupt state reported and
recovered, never silently emptied; atomic per-job state saves; per-job wait
timeout so a hung seat cannot block the loop. 26 DaemonTests including
real-handler paths with a stub harness (TOB-9).
