# Lesson bundle: party-selector-nearest-start-within-skew-window

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-selector-nearest-start-within-skew-window
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/PiSessionUsage.swift, Tests/TobKitTests/PartyDpsTests.swift
- **Acceptance**: The per-terminal session selector picks the session whose header timestamp is nearest the terminal's anchor within the 5s skew window; a failing-first pin spaces two sessions 2s-inside and 1s-after the anchor and asserts the near-own one wins; the existing shared-cwd pin (skew case: session 1s before its terminal) still passes

## Evidence

- Verification commit: `cab211cc2a214c18199869bb5627a28729cf2937`
- Base commit: `e82bd2d5504a55c66e17e19153563cb474428a77`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

External finding from the Grok dogfood (read-only, plan mode — no report
file, verdict delivered in-terminal). corvid-agent's #115 review missed it
because the original pin spaces its headers 8s apart, outside the 5s window;
the 5s lookback and the "earliest" tie-break interacted into a steal.

## From the change's testing.md

# Testing

- Full suite on this branch (main 692 + the new pin): 693 tests, 1 skipped,
  0 failures; lint clean. (The q-12 slice-1 branch independently counts 698
  with its 5 new tests; the branches merge cleanly.)
- Pins: `testSelectorNeverLetsTheSkewLookbackStealAnEarlierSession`
  (failing-first: failed at the merged code, passes at the fix),
  `testPartySeatsSharedCwdTerminalsGetTheirOwnSessionRates` (skew tolerance
  survives), the UTF-8 edge pin still green.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 (selector clause) | The failing-first pin failed at the merged #115 predicate and passes at the nearest-start fix; the original shared-cwd pin (session 1s before its terminal) still passes; full suite green; lint clean. |

## Where these lessons go

- `specs/core/context.md`
