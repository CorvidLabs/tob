---
change: daemon-job-terminal-cleanup
artifact: docs
---

# Docs

No user-facing docs change: the daemon's user-visible behavior (status table,
log lines, catch-up) is unchanged; the new stderr line goes to the launchd
error log (`~/Library/Logs/tob-daemon.log`), which no doc currently describes
line-by-line. `docs/DEVELOPERS.md`'s module list gains nothing new —
`DaemonJobResult.swift` is an extraction, and the file tree there already names
`Daemon.swift` broadly. REQ-daemon-8 lives in the canonical spec, which is the
documentation of record for daemon behavior.

If a later change documents the daemon's log channels, it should describe both:
the state-dir `daemon.log` (one line per run: timestamp, job, seat, schedule,
outcome, reason class) and the stderr error log (machine-side spawn/wait/seat
failures, sanitized).
