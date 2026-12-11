---
change: daemon-job-terminal-cleanup
artifact: tasks
---

# Tasks

- [x] `StubHarness` records kills (with optional injected kill error); `makeRunner` returns the harness; existing call sites updated
- [x] `DaemonRunner.runJob` captures the sessionID and kills the terminal after the run settles (any outcome) and on wait failure; kill failures swallowed
- [x] Sanitized stderr error lines on spawn-failed and wait-failed paths
- [x] `DaemonJobResult` extracted to `Sources/TobKit/DaemonJobResult.swift` (lint ceiling)
- [x] REQ-daemon-8 added to `specs/daemon/requirements.md`
- [x] Four pins in `DaemonTests`: kill after done; kill after error outcome; kill failure never changes the recorded outcome; spawn failure kills nothing and spawns nothing
- [x] Full suite green (709 tests, 1 skipped, 0 failures) and `tools/lint_limits.py` clean