---
spec: daemon.spec.md
---

# Requirements

### REQ-daemon-1

`tob daemon` SHALL run in the foreground as a resident process: it loads job
definitions from `[daemon]`/`[[daemon.jobs]]` in the tob config, ticks every
30 seconds, and for each due job SHALL spawn the job's bound seat through the
harness trait with the job's task text and cwd, wait for the run to finish,
and append one log line (UTC timestamp, job name, outcome) to the daemon log.
The daemon SHALL also own the live rune sessions the party conductor starts:
it holds the RuneHarness and the rune PTY children, and a later tob command
SHALL read (bounded transcript) or stop (kill) a conductor-started rune
session by asking the daemon; the harness session-store file remains the
outcome record, not the living session.

Acceptance Criteria:
- With a stub harness and a temp config, one due job spawns the seat once with the job's task and cwd, waits, and appends exactly one log line naming job and outcome.
- A rune session started by the conductor survives the requesting tob process; a later tob process reads its transcript and stops it through the daemon (tested where the machine allows, else recorded as live evidence with the exact commands).
- When the daemon is absent, a read or stop of a rune session fails with a plain message naming the daemon and the fix, never a hang.

### REQ-daemon-2

A job SHALL declare `name`, `seat`, `schedule` (`daily@HH:MM` local time),
`cwd`, and `task`. A job naming an unknown or incomplete seat, or a malformed
schedule, SHALL fail before any spawn with a plain message naming the job and
the fix, and exit non-zero (TOB-2, TOB-6).

Acceptance Criteria:
- A config job naming an unknown seat exits non-zero, prints a message naming the job and the fix, and spawns nothing.

### REQ-daemon-3

The daemon SHALL hold a single-instance lock (`~/.local/state/tob/daemon.lock`
with its PID). A second concurrent start SHALL refuse with a plain message and
exit non-zero. A lock older than 24 hours SHALL be reclaimed.

Acceptance Criteria:
- With the lock held by a live PID, a second start exits non-zero with a plain refusal; a 25h-old lock is reclaimed and start succeeds.

### REQ-daemon-4

`tob daemon --once` SHALL evaluate due jobs once and exit. `tob daemon
status` SHALL print the configured jobs and each job's last run result from
the daemon state file, without starting anything.

Acceptance Criteria:
- `--once` evaluates and exits without looping; `status` prints the job table and last results with nothing spawned.

### REQ-daemon-5

A daily job whose scheduled time passed while the daemon was not running SHALL run
exactly once on the next start (missed-run catch-up), using the recorded
last-run state in `~/.local/state/tob/daemon-state.json`.

Acceptance Criteria:
- A daily job whose time passed while stopped runs exactly once on the next start;
  a job already run today does not rerun.
- Clarified by live finding (q-3 facts roll-up, 2026-12-10): the recorded run time
  is the job's real finish time, never the tick's start — two jobs in one tick 28
  minutes apart read 28 minutes apart. Every run also records the schedule SLOT it
  was for, and the already-done check compares that slot (a catch-up that finishes
  before its own slot does not double-fire at the next tick).
- A job in flight is visible: the daemon writes a running marker (job → started-at)
  into the state file before the spawn and clears it after the record, and the
  status table renders "running since <time>" with outcome "running" — never a
  false "never" for work in flight.
- New (q-10): the state file SHALL also keep a bounded run HISTORY — one record
  appended per job run, oldest first, capped at 50 with the oldest dropped past the
  cap — and each record SHALL name its job, its real finish time, its outcome and
  the slot it was for. A state file with no `history` key SHALL load as an empty
  history, never as corrupt (the lenient-decode rule the `running` key already
  follows), because a corrupt state re-fires every daily job.
- New (q-10): `tob daemon status` SHALL render the five newest history records
  after the job table, each with its real finish time, job, outcome and slot. An
  empty history SHALL add no section, so a state file from before the history keeps
  the table it always had.
- New (q-10): an in-flight marker left by a dead daemon SHALL be cleared at the
  next tick with an `interrupted` log line, and SHALL record no run — neither a
  history entry nor a last-run time for a job that never finished.

### REQ-daemon-6

The daemon and its log SHALL never contain a secret: task text and log lines
are recorded as configured, but the daemon SHALL never print config values
beyond job names, seats, schedules and outcomes, and SHALL never echo harness
environment or credential material (TOB-4).

Acceptance Criteria:
- Log and output contain no credential material; review of the log writer shows only timestamp, job name, seat, schedule, outcome.

### REQ-daemon-7

Tests SHALL exercise the daemon runner end-to-end against a stub harness and
the real command handler with a temporary config, covering due/missed
scheduling, seat-refusal, and lock refusal (TOB-9).

Acceptance Criteria:
- `swift test` runs the new suite; the handler test uses a temporary config file and the stub harness end to end.


### REQ-daemon-8

**Finding (live, 2026-12-11 ~23:50–00:20 MST):** daemon jobs are not repeatable.
`DaemonCore.runJob` spawns each job's terminal under the seat's FIXED spawn name
(`tob-<seat>`, `AgentCommandHarness.spawnName(for:)`), waits for the turn to
settle, and returns WITHOUT killing the session. Herdr terminals stay alive
after their turn finishes (`state: done`, terminal live), so the fixed name
stays taken. Evidence:

- `daemon.log`: 2026-12-10T04:30:43Z morning-hygiene `done` — then every later
  spawn for a seat with a live terminal fails: 14:30/15:00Z `spawn-failed`
  (morning jobs), 2026-12-11T06:43:03Z both new night jobs `spawn-failed`.
- Live debug (throwaway patched build, launchd context): the swallowed error is
  `hc run` exit 1 — `{"kind":"name_taken","message":"a live terminal is already
  named \"tob-bonsai\""}` — while a raw `hc run --bg` with the identical argv
  and launchd environment succeeds once the name is free.
- Consequence: each seat's daemon job can succeed at most ONCE until the stale
  terminal dies by outside intervention.

Acceptance Criteria:
- After a settled run (any outcome) the harness records a kill of the spawned session; a kill failure leaves the recorded outcome unchanged.
- A wait failure (timeout) still kills the session.
- A spawn-failed run writes one stderr line naming the job and the sanitized error, with no task text.
- `swift test` pins all of these against the stub harness (DaemonTests).

**Fix:** the daemon cleans up the terminal it owns after the run settles. In
`DaemonCore.runJob`: capture the spawn's sessionID (currently discarded as
`_`), and after `harness.wait` settles — on ANY outcome (done, blocked, error,
message, unobserved) and also on the wait-failure path (timeout) — best-effort
`harness.kill(sessionID)`. Kill errors are swallowed (best-effort) and never
change the recorded outcome: the run result stays what the wait produced.
Report-only daemon jobs leave no terminal behind and the seat's spawn name is
free for the next run.

**New requirement REQ-daemon-8:** After a daemon job's run settles (any wait
outcome, or a wait failure), the daemon SHALL kill the job's spawned session
(best-effort; a kill failure SHALL be swallowed and SHALL NOT change the
recorded outcome or reason), so the seat's spawn name is free for the next run
and a report-only job leaves no terminal behind.

**Second finding (same live debug, part of this requirement):** `spawn-failed` / `seat-unresolved`
results carry a sanitized single-line `detail` (`plainReason`), but nothing
persists it — the state file encodes only at/job/outcome/slot, and the daemon
log line omits it. Tonight's diagnosis required a throwaway patched build; the
real error (`name_taken`) should have been one log line. The daemon's stderr
log (launchd `StandardErrorPath`, `~/Library/Logs/tob-daemon.log`) already
excludes task text, cwd, seat output and credential material by REQ-daemon-6;
a sanitized machine-side spawn/seat error (`plainReason(error)`) is none of
those — it is a harness/seat-resolution error string.

**Fix:** in `DaemonCore.runJob`, both error paths (`seat-unresolved`,
`spawn-failed`) additionally write one sanitized line
(`DEBUG-free: "tob daemon: job <name> <reason>: <plainReason(error)>"`) to
stderr before returning the result. stderr goes to the daemon error log under
launchd and is the existing machine-error channel (config/validation problems
already print there). No task text, cwd, seat output or env is included.

### Spec surface

- `specs/daemon/requirements.md`: new REQ-daemon-8 (terminal cleanup +
  error-detail line); REQ-daemon-6's AC gains one clarifying sentence (the
  stderr error line names job + reason only).
- Code: `Sources/TobKit/Daemon.swift` (`DaemonRunner.runJob`).
- Tests: `Tests/TobKitTests/DaemonTests.swift` — the stub harness records
  kill calls; pins: (1) after a settled run the harness killed the spawned
  session; (2) a kill failure does not change the recorded outcome; (3) a
  wait-failure (timeout) path still kills; (4) the stderr error line appears
  for a spawn-failed run and contains no task text.

