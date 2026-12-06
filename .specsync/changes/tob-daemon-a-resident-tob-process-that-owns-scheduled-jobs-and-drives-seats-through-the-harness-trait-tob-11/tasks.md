---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: tasks
---

# Tasks

## Steps

- [x] T1 TobKit/Daemon.swift: DaemonJob config type + validation, DaemonScheduler (due + missed-run), Daemon runner over the Harness trait with log/state sinks and lock.
- [x] T2 tob/Commands/Daemon.swift: run loop (30s tick), --once, status; register in Tob.swift.
- [x] T3 Tests/TobKitTests/DaemonTests.swift: scheduler cases, refusals, runner vs stub harness, lock, temp-config handler test.
- [x] T4 specs/daemon files list + README/docs touch + changelog entry.

## Done when

- `swift test` passes including the new suite; `tob daemon --help` reads cleanly; a dry config with an unknown seat exits non-zero with a plain message.
