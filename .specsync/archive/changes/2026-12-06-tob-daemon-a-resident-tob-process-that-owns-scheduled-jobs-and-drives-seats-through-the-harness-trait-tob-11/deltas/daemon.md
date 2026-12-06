# Delta — daemon

New module `daemon` (TOB-11, Leif 2026-12-05: "tob should be the daemon and
then it drive all of it"). A resident `tob daemon` process owns scheduled
jobs and drives seats through the harness trait, replacing ad-hoc launchd
wrapper scripts.

## Added

### REQUIREMENT REQ-daemon-1

`tob daemon` SHALL run in the foreground as a resident process: it loads job
definitions from `[daemon]`/`[[daemon.jobs]]` in the tob config, ticks every
30 seconds, and for each due job SHALL spawn the job's bound seat through the
harness trait with the job's task text and cwd, wait for the run to finish,
and append one log line (UTC timestamp, job name, outcome) to the daemon log.

Acceptance Criteria:
- With a stub harness and a temp config, one due job spawns the seat once with the job's task and cwd, waits, and appends exactly one log line naming job and outcome.
### REQUIREMENT REQ-daemon-2

A job SHALL declare `name`, `seat`, `schedule` (`daily@HH:MM` local time),
`cwd`, and `task`. A job naming an unknown or incomplete seat, or a malformed
schedule, SHALL fail before any spawn with a plain message naming the job and
the fix, and exit non-zero (TOB-2, TOB-6).

Acceptance Criteria:
- A config job naming an unknown seat exits non-zero, prints a message naming the job and the fix, and spawns nothing.
### REQUIREMENT REQ-daemon-3

The daemon SHALL hold a single-instance lock (`~/.local/state/tob/daemon.lock`
with its PID). A second concurrent start SHALL refuse with a plain message and
exit non-zero. A lock older than 24 hours SHALL be reclaimed.

Acceptance Criteria:
- With the lock held by a live PID, a second start exits non-zero with a plain refusal; a 25h-old lock is reclaimed and start succeeds.
### REQUIREMENT REQ-daemon-4

`tob daemon --once` SHALL evaluate due jobs once and exit. `tob daemon
status` SHALL print the configured jobs and each job's last run result from
the daemon state file, without starting anything.

Acceptance Criteria:
- `--once` evaluates and exits without looping; `status` prints the job table and last results with nothing spawned.
### REQUIREMENT REQ-daemon-5

A daily job whose scheduled time passed while the daemon was not running SHALL run exactly once on the next start (missed-run catch-up), using the recorded
last-run state in `~/.local/state/tob/daemon-state.json`.

Acceptance Criteria:
- A daily job whose time passed while stopped runs exactly once on the next start; a job already run today does not rerun.
### REQUIREMENT REQ-daemon-6

The daemon and its log SHALL never contain a secret: task text and log lines
are recorded as configured, but the daemon SHALL never print config values
beyond job names, seats, schedules and outcomes, and SHALL never echo harness
environment or credential material (TOB-4).

Acceptance Criteria:
- Log and output contain no credential material; review of the log writer shows only timestamp, job name, seat, schedule, outcome.
### REQUIREMENT REQ-daemon-7

Tests SHALL exercise the daemon runner end-to-end against a stub harness and
the real command handler with a temporary config, covering due/missed
scheduling, seat-refusal, and lock refusal (TOB-9).

Acceptance Criteria:
- `swift test` runs the new suite; the handler test uses a temporary config file and the stub harness end to end.