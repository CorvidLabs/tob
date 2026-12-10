---
change: bounded-daemon-run-history
artifact: tasks
---

# Tasks

- [x] `DaemonRunRecord.job` (optional, names the job in a flat history).
- [x] `DaemonState.history`, `historyCap = 50`, `record(_:)` with front trim.
- [x] Lenient decode: an absent `history` key is an empty list.
- [x] `DaemonRunner.runOnce` appends one record per job run, before the save.
- [x] `DaemonCore.statusTable` renders the five newest records (`recent runs`).
- [x] Pins: append order and outcomes, the cap, lenient decode, the round trip,
      the status-table section, and the strengthened stale-marker pin.
- [x] Full suite (688 tests, 1 skip, 0 failures) and `tools/lint_limits.py` clean.
- [x] Real `tob daemon status`: the live pre-history state renders unchanged, and
      a seeded state renders the new section.
- [x] Human approval of the change definition — Leif's pre-approved day gate (pi chat batch interview, 2026-12-10 ~14:05 MST: "Pre-approve all" for q-8/q-9/q-10 ship gates).
