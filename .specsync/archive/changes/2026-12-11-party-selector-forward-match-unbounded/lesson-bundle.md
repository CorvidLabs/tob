# Lesson bundle: party-selector-forward-match-unbounded

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-selector-forward-match-unbounded
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/PiSessionUsage.swift, Tests/TobKitTests/PartyDpsTests.swift
- **Acceptance**: The forward match has no upper bound: beyond +5s the earliest at/after session wins; failing-first pin at anchor+10s (red at the two-sided window, verified); the skew and shared-cwd pins stay green

## Evidence

- Verification commit: `7d3584147c6cb2df4f37347533ffab1ac3c98736`
- Base commit: `0d4152138e2a66ae378b84629a000063aa9efa96`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Round-1 review of PR #123 by corvid-agent (2026-12-11). The reviewer's
suggested shape (near-window nearest + unbounded earliest-later) is what
this change implements, plus the red-verified pin they asked for.

## From the change's testing.md

# Testing

- Full suite: 694 tests, 1 skipped, 0 failures; lint clean.
- Pins: `testSelectorMatchesASessionStartedLongAfterTheTerminal` (anchor+10s;
  failed at the two-sided window — red-verified by hand — passes at the fix);
  the Grok round-5 steal pin and the shared-cwd skew pin both stay green
  (PartyDpsTests 21/0).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 (selector clause) | Red-verified failing-first pin at anchor+10s; all prior selector pins green; suite 694/1/0; lint clean. |

## Where these lessons go

- `specs/core/context.md`
