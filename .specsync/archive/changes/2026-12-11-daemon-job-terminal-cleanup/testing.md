---
change: daemon-job-terminal-cleanup
artifact: testing
---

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
