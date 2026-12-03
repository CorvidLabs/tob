---
change: release-0-4-1-version-bump-pins-agree
---
# Plan

## Approach
One mechanical sweep: replace the 0.4.0 pins with 0.4.1 in the test
assertion messages, the two spec requirements files, the two spec testing
checklists, and README; CHANGELOG/TobKit/Tob are already 0.4.1.

## Out of scope
No behavior changes; no new features; the 0.4.1 batch content itself.

## Steps
1. Update the pins (tests messages, specs, README).
2. swift test green (412).

## Risks
None beyond a missed pin — corvid-agent's rg command checks.

## Constraints consulted
corvid-agent's PR #71 review; the tob release flow (tag + release never
skipped).
