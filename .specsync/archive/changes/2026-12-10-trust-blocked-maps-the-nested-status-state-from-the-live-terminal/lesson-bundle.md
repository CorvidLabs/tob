# Lesson bundle: trust-blocked-maps-the-nested-status-state-from-the-live-terminal

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Trust-blocked-maps-the-nested-status-state-from-the-live-terminal
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/TobKit/HerdrHarness.swift,Tests/TobKitTests
- **Acceptance**: The live capture (state live + status.state blocked + sent:false) settles .blocked with exit 9; a refusal with no blocked shape anywhere stays an error (exit 1); both pinned by tests replaying the exact captured JSON

## Evidence

- Verification commit: `823d090a2e160c75de9dfded45c6dc75e2c86ce3`
- Base commit: `54cdefb6d297f5a9a995a3b51145f36d3074e442`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Grok dogfood round 4 (2026-12-10) MAJOR B: the trust-dialog fix from round 3
keyed the .blocked mapping off the top-level state only. The live capture
(/tmp/grok-df3-out/hc-get-t1sj.json) is top-level state "live" with nested
status.state "blocked" and first_message.sent false — so the live shape
still settled as .error (exit 1) and never reached the exit-9 branch.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
