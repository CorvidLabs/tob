# Plan

## Approach
Delete the unapproved paraphrase block (it never materialized from an approved
delta; its distinctive clause — checksum beside every asset — lives in the
approved two-phase text already). Retitle. Fix the two header comments.

## Out of scope
F2 (upstream tooling), the flip itself (tob#52), records decisions.

## Steps
1. Canonical edit via delta. 2. Workflow comments. 3. check/approve/ship, PR.

## Risks
None beyond wording; the approved text is byte-identical to the archive.

## Constraints consulted
Astra r8 (F0/F1/F2); the ci-two-phase-1 approved delta (archive).
