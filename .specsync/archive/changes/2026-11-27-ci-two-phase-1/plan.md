# Plan

## Approach
Rewrite REQ-ci-1's canonical text via the delta (first write of the new ci module,
so the delta IS the source); workflows already match the pre-switch phase.

## Out of scope
The hosted flip itself (rides with the visibility switch, Leif's call).

## Steps
1. Delta with the two-phase REQ text. 2. check/approve/ship. 3. Push to tob#51's branch.

## Risks
The flip could be forgotten at switch time — mitigated by the embedded
instructions + the quest ledger TODO.

## Constraints consulted
Advisor reports public-ci-{astra,fable}.md; tob#51 run 46018167142.
