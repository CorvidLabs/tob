---
change: daemon-job-terminal-cleanup
artifact: context
---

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
