# Lesson bundle: daemon-job-terminal-cleanup

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Daemon-job-terminal-cleanup
- **Kind**: Feature
- **Specs**: daemon
- **Paths**: Sources/TobKit/Daemon.swift, Sources/TobKit/DaemonJobResult.swift, Tests/TobKitTests/DaemonTests.swift, specs/daemon/requirements.md
- **Acceptance**: After a settled daemon job run (any wait outcome) the harness records a kill of the spawned session; a wait failure also kills; a kill failure never changes the recorded outcome; a spawn failure kills nothing and writes one sanitized stderr line naming the job and the error, with no task text; swift test pins all of these (DaemonTests, stub harness)

## Evidence

- Verification commit: `83200cd8b908f11e89b57c466ce8ae8d9d6d56c8`
- Base commit: `07b7db377983351c01289eeb7ee26f28147d467d`
- Verified by: `specsync check --spec daemon`

## From the change's context.md

# Context

## The problem

Daemon jobs are not repeatable. `DaemonCore.runJob` spawns each job's terminal
under the seat's FIXED spawn name (`tob-<seat>`) and never kills the session
after the run. Herdr terminals stay alive after their turn finishes
(`state: done`, terminal live), so the name stays taken: each seat's job can
succeed at most once, ever.

## How it was noticed

The two overnight quests Leif added (2026-12-11 ~23:35 MST: night-readme-recheck
qwen4@00:30, night-dogfood bonsai@02:00) errored instantly on the daemon
restart at 23:43, same `reason=spawn-failed` class as the 12-10 07:30/08:00
morning jobs. `daemon.log` shows exactly one success ever
(2026-12-10T04:30:43Z morning-hygiene `done`) — then every later spawn for a
seat with a live terminal failed.

## Diagnosis path (2026-12-12, ~00:00–00:20 MST)

1. Raw `hc run --bg` from a shell: works. Same command under a launchd probe
   agent with the daemon's exact plist environment: works. No-TTY: works.
2. `Shell.run` uses direct argv (no shell interpolation) — task text with
   parens/semicolons is not the cause.
3. The daemon computes `plainReason(error)` for spawn failures but persists it
   NOWHERE (state file encodes only at/job/outcome/slot) — the actual error was
   invisible. A throwaway patched build (stderr line) under a launchd debug
   agent caught it live:
   `hc exited 1: {"kind":"name_taken","message":"a live terminal is already named \"tob-bonsai\""}`.
4. `hc ls` showed the squatters: `t1sr tob-bonsai` (done), `t1st tob-qwen4`
   (done), `t1ss tob-weekly-facts` (done) — leftovers of earlier tob drives.
   Killing them freed the names.

## Constraints / prior decisions honored

- REQ-daemon-6: the daemon never logs task text, cwd, seat output, env — the
  new stderr line carries only job name + sanitized machine reason.
- TOB-9: pins run through the real runner with the stub harness.
- Leif's 2026-12-11 "Fix tonight" (message 10112) approved this change's scope;
  the gate citation is on the approval.

## Already ruled out

- Renaming daemon spawns per-job or per-run: moves the collision (yesterday's
  terminal blocks today's), doesn't fix it.
- Concurrency/timing, seat resolution, PATH, TTY absence: all tested clean.

## Immediate unblock (pre-change, operational)

The three stale terminals were killed so tonight's 00:30/02:00 quests could
spawn. Without this change, tonight's runs re-squat the names and tomorrow's
07:30 morning-hygiene fails again — the change is what makes the fix stick.

## From the change's testing.md

# Testing

## What was run

- `swift test` (full suite): **709 tests, 1 skipped, 0 failures** on the change
  branch (base 07b7db37 had 705 tests / 1 skip / 0 failures; +4 pins).
- `python3 tools/lint_limits.py`: clean — every file under 800 lines (the change
  extracts `DaemonJobResult.swift`, 44 lines, to keep `Daemon.swift` at 776),
  every function at complexity 15 or under.

## New pins (DaemonTests, stub harness through the real runner)

- `testRunnerKillsTheJobTerminalAfterTheRunSettles` — after a `.done` run the
  harness recorded exactly one kill of the spawned session.
- `testRunnerKillsAfterAnErrorOutcomeToo` — an `.error` outcome still cleans up
  the terminal; the recorded outcome stays `error`.
- `testAKillFailureNeverChangesTheRecordedOutcome` — an injected kill error is
  swallowed; the log still records `outcome=done`.
- `testRunnerKillsAfterSpawnSucceedsButWaitFails`'s companion: a `spawn-failed`
  run (injected hc `name_taken` error) kills nothing (nothing was spawned),
  records `reason=spawn-failed`, and the stderr line carries the sanitized
  error with no task text (the task text pin: `"secret task text"` never
  appears — the existing REQ-daemon-6 pin still passes).

## Real-path evidence (live, pre-change)

- The bug reproduced under launchd with a throwaway patched build: the swallowed
  spawn error was `hc exited 1: {"kind":"name_taken","message":"a live terminal
  is already named \"tob-bonsai\""}` while a raw `hc run --bg` with identical
  argv and the launchd environment succeeded once the name was freed.
- The three stale terminals (`tob-bonsai`, `tob-qwen4`, `tob-weekly-facts`, all
  `state: done`) were the squatters; killing them freed the names (verified via
  `hc ls`).

## Where these lessons go

- `specs/daemon/context.md`
