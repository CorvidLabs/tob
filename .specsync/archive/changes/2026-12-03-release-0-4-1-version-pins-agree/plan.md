---
change: release-0-4-1-version-pins-agree
---
# Plan

## Approach
Restore the original requirement texts from main and change only 0.4.0 →
0.4.1 (plus TobKit v0.2.0 → v0.4.1). Deltas quote the canonical text verbatim.

## Out of scope
Behavior changes; the batch content itself (merged in #70).

## Steps
1. Version-pin sweep on the four spec files (README/test already 0.4.1).
2. swift test green (412); rg confirms no stray pins.

## Risks
None beyond a missed pin — corvid-agent's rg check verifies.

## Constraints consulted
corvid-agent's #71 and #72 reviews; astra's v0.4.0 verdict (the v0.2.0 pin
as the 0.4.1 fast-follow); the release flow (tags/releases never skipped).
