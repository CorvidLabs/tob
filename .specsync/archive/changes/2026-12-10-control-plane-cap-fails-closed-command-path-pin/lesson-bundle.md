# Lesson bundle: control-plane-cap-fails-closed-command-path-pin

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Control-plane-cap-fails-closed-command-path-pin
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/AgentsLive.swift, Sources/tob/Commands/AgentsCommand.swift, Sources/tob/Commands/Harness.swift, Tests/TobKitTests/AgentsLiveTests.swift
- **Acceptance**: With a cap set, an unavailable source makes the live count UNKNOWN and tob harness run refuses fail-closed naming the cap and each dead source; the refusal is pinned at the real command level (binary exits 1, no writer-guard record claimed); quoted max_live accepted; REQ-core-62 citations correct; dead code removed

## Evidence

- Verification commit: `d798882c2c027e8baa6d73d0dfd8473f872f3785`
- Base commit: `d9b4e62af451ad2a301850ea7d5e9828cdf57737`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Round-1 review of PR #122 (corvid-agent, 2026-12-10). The fail-open shape was
real: `count` only sums answering sources, so a down hc zeroed the count.

## From the change's testing.md

# Testing

- Full suite: 702 tests, 1 skipped, 0 failures; lint clean.
- Pins: `testCapUnknownRefusalNamesTheCapAndTheDeadSource`,
  `testHarnessRunAtTheCapRefusesAtTheCommandLineWithoutClaimingTheGuard`
  (real binary, max_live=0, no hc, exit 1, zero writer-guard records),
  `testQuotedMaxLiveIsAccepted`.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | The fail-closed pins and the command-path subprocess pin pass; full suite 702/1/0; lint clean. |

## Where these lessons go

- `specs/core/context.md`
