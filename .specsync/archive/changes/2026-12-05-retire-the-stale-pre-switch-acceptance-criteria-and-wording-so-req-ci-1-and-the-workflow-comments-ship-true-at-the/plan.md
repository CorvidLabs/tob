---
change: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
artifact: plan
---

# Plan

## Approach

Edit the three workflow files' comments and docs/DEVELOPERS.md; rewrite
REQ-ci-1's acceptance criteria via the delta; verify specsync check green.

## Out of scope

The normative REQ-ci-1 text (its two-phase narrative remains correct);
runner-selector values (the flip PR's commits own those).

## Steps

1. Comment + docs edits (already in the branch commits).
2. Delta: REQ-ci-1 AC list re-pointed at the post-switch criteria.
3. specsync check; PR #92 review; merge at the flip.

## Risks

- None new: text-only; the selectors were already flipped by the flip commits.

## Constraints Consulted

REQ-ci-1 (both phases); corvid-agent review on #92 (2026-12-05); Leif's
"require approval for all external contributors" plan.
