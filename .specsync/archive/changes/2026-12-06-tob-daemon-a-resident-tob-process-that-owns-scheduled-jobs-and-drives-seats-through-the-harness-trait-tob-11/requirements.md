---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: requirements
---

# Requirements

See delta `deltas/daemon.md` for REQ-daemon-1..7. Summary:

1. `tob daemon` runs foreground, resident; drives due jobs through the harness trait.
2. Jobs are config (`[[daemon.jobs]]` in tob.toml): name, seat, schedule, cwd, task.
3. One line appended to the daemon log per job run; secrets never logged (TOB-4).
4. Single instance; a second start refuses with a plain message, non-zero (TOB-6).
5. `--once` for a single due-check; `status` prints the job table and last results.
6. A daily job whose time passed while tob was down runs once on next start (missed-run catch-up).
7. Unknown seat, missing config, or harness failure exits non-zero with a plain message (TOB-2/TOB-6).
