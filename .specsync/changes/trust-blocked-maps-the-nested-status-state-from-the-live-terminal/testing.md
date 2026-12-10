---
change: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
artifact: testing
---

# Testing

- testLiveStateWithNestedBlockedStatusAndRefusedSentMapsToBlocked: the exact
  live capture JSON (state live, status.state blocked, sent false) settles
  .blocked and isBlocked is true.
- testRefusedSentWithoutAnyBlockedShapeStaysError: a working nested status
  with a sent:false refusal stays .error — the old pin narrowed correctly.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | In-tree at commit a02ca1cd (branch head 82f8ed920f422939a41da2d26d6eb2cb4ad24838): both pins pass; the live capture JSON replays to .blocked. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 660 tests, with 1 test skipped and 0 failures (0 unexpected) in 128.417 (128.466) seconds`
- Exit code: 0
- Commit SHA at recording: 82f8ed920f422939a41da2d26d6eb2cb4ad24838
- Lint: clean.
