# Delta — daemon-job-terminal-cleanup

## Modified

### REQUIREMENT REQ-daemon-8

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