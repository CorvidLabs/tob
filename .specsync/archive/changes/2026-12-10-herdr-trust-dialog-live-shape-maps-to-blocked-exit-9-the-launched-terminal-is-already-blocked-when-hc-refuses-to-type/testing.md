---
change: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
artifact: testing
---

# Testing

- Fake-hc `trust-refused` mode replays the live shape; the trust-dialog pin
  asserts `.blocked` from it.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | `swift test --filter HarnessFakeHcTests`: 12 tests, 0 failures — `testFakeHcTemplateLaunchBlockedOnTrustDialogSurfacesBlockedOutcome` spawns with the live payload (`sent: false`, `state: blocked`) and asserts `.blocked`; `testFakeHcTemplateLaunchDeliversBodyThenTask` pins body-then-task. The exit-9 mapping in `tob harness run`'s `.blocked` branch names the seat, session id and cwd (shipped in the trust-dialog change, now actually reachable). |

## Verification evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) on branch `trust-live-shape`.
- Raw summary line: `Executed 650 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 127.583 (127.626) seconds`
- Exit code: 0
- Commit SHA at recording: `ac7b1346df8da1872f8567b97b741c5af8b0ad89`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).
