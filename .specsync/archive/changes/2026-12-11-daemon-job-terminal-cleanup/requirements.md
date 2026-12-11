---
change: daemon-job-terminal-cleanup
artifact: requirements
---

# Requirements

REQ-daemon-8 (new, `specs/daemon/requirements.md`): after a daemon job's run
settles — any wait outcome (done, blocked, error, message, no-turn,
unobserved) or a wait failure such as the job timeout — the daemon SHALL kill
the job's spawned session, best-effort; a kill failure SHALL be swallowed and
SHALL NOT change the recorded outcome or reason. The daemon owns its job
terminals (REQ-daemon-1), a report-only job leaves no terminal behind, and the
seat's spawn name is free for the next run (a herdr terminal stays alive after
its turn finishes, so a fixed-name spawn without cleanup can never run twice —
live finding 2026-12-12: hc `name_taken` on every run after a seat's first
success).

On a seat-refusal or spawn failure the daemon SHALL additionally write ONE
sanitized machine-side error line (job name, reason class, the harness or
seat-resolution error text) to stderr — the daemon's existing machine-error
channel. The line SHALL never carry task text, cwd, seat output, harness
environment or credential material (REQ-daemon-6 clarifier).

Acceptance Criteria:
- After a settled run (any outcome) the harness records a kill of the spawned session; a kill failure leaves the recorded outcome unchanged.
- A wait failure (timeout) still kills the session.
- A spawn-failed run writes one stderr line naming the job and the sanitized error, with no task text.
- `swift test` pins all of these against the stub harness (DaemonTests).
