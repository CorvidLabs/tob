---
change: daemon-job-terminal-cleanup
artifact: plan
---

# Plan

## Approach

Two code changes in `Sources/TobKit/Daemon.swift`'s `DaemonRunner.runJob`, one
extraction, spec text, and stub-harness pins:

1. Capture the spawn's `sessionID` (currently discarded as `_`). After
   `harness.wait` settles — any outcome — best-effort `try? harness.kill(sessionID)`.
   On the wait-failure path (timeout etc.) kill too. Kill failures are swallowed
   and never change the recorded result.
2. On the `seat-unresolved` and `spawn-failed` (and `wait-failed`) error paths,
   write ONE sanitized line (`tob daemon: job <name> <reason>: <plainReason>`)
   to `FileHandle.standardError` — the launchd `StandardErrorPath` channel.
3. Extract `DaemonJobResult` into `Sources/TobKit/DaemonJobResult.swift`:
   `Daemon.swift` was already near the lint ceiling and the additions push it
   past 800 lines.
4. `specs/daemon/requirements.md`: add REQ-daemon-8 (terminal cleanup + stderr
   error line) with its acceptance criteria.
5. `Tests/TobKitTests/DaemonTests.swift`: record kills in `StubHarness` (with an
   optional injected kill error) and add four pins.

## Out of scope

- Reusing an existing live terminal instead of killing it (a different design
  with turn-accumulation semantics — a follow-up if wanted).
- Renaming daemon spawns to per-job unique names (would move the collision,
  not fix it: yesterday's terminal would block today's).
- Persisting `detail` into `daemon-state.json` history (the stderr line covers
  the diagnostic need; the state schema stays unchanged).
- The rune backend's session lifecycle (daemon jobs run through the herdr
  backend; REQ-daemon-1's rune ownership is unchanged).

## Steps

1. `StubHarness`: record kills, optional `killError`; `makeRunner` returns the
   harness; fix existing destructuring call sites.
2. `DaemonRunner.runJob`: capture sessionID; kill after settle; kill on wait
   failure; sanitized stderr lines on spawn/wait failure.
3. Extract `DaemonJobResult` to its own file (lint ceiling).
4. REQ-daemon-8 into `specs/daemon/requirements.md`.
5. Four pins in `DaemonTests`; full `swift test` + `tools/lint_limits.py`.

## Risks

- Killing a terminal whose turn is `.message`/`.blocked` could discard work the
  seat was still doing — accepted: the wait already returned, and these are
  bounded report-only jobs; the alternative (a squatted name) breaks every
  later run.
- A kill failure on a herdr terminal leaves the name taken (behavior identical
  to today, honestly recorded as the wait's outcome).

## Constraints consulted

- REQ-daemon-6: the daemon never logs task text, cwd, seat output, or credential
  material — the stderr line carries only job name + machine-side reason.
- TOB-9: pins run against the stub harness through the real runner.
- TOB-11: the daemon drives seats; owning a terminal includes cleaning it up.
