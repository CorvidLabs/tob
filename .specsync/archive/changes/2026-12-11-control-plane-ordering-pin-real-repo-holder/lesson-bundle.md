# Lesson bundle: control-plane-ordering-pin-real-repo-holder

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Control-plane-ordering-pin-real-repo-holder
- **Kind**: Feature
- **Specs**: core
- **Paths**: Tests/TobKitTests/AgentsLiveTests.swift, Sources/TobKit/AgentsLive.swift
- **Acceptance**: The command-path ordering pin uses a real git repo pre-seeded with a live holder so a guard-first order fails the pin (red-verified); capUnknownRefusal never prints an empty reason

## Evidence

- Verification commit: `6097044b82181be9093dbc3d712c6aa298eb1572`
- Base commit: `a8d3bc69ec8d69af830b7012727041becde69348`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Round-2 review of PR #122 (corvid-agent, 2026-12-11). The empty-.git probe
checkout silently no-op'd the writer guard, so the ordering claim was
untested; the seeded-holder shape makes the wrong order observable.

## From the change's testing.md

# Testing

- Full suite: 702 tests, 1 skipped, 0 failures; lint clean.
- Red-check recorded: with the cap block moved below `GitWriterGuard.claim`,
  the pin failed with the guard's "held by another live agent" refusal (the
  exact wrong-order shape); restored, the pin passes with the cap wording and
  only the seeded holder remains.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | The ordering is now observable at the command level: red at guard-first (verified), green at cap-first; suite 702/1/0; lint clean. |

## Where these lessons go

- `specs/core/context.md`
