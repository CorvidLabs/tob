---
change: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
artifact: plan
---

# Plan

1. release.yml: runs-on back to `[self-hosted, macOS, ARM64]` with the
   budget decision recorded in a comment. [x]
2. ci.yml guard job: runs-on self-hosted; the hosted-release check inverted
   to the private-phase rule; the public-phase grep narrowed to runs-on
   lines so comments cannot false-fail. [x]
3. REQ-ci-1 amended in deltas/ci.md; jobs.guard row updated in the
   materialization. [x]
4. Full swift test + lint; evidence recorded per REQ-core-58. [x]
5. specsync change check --commit, scoped human review (ask Leif first),
   ship. [ ]

## Approach

1. release.yml: runs-on back to `[self-hosted, macOS, ARM64]` with the
   budget decision recorded in a comment.
2. ci.yml guard job: runs-on self-hosted; the hosted-release check inverted
   to the private-phase rule; the public-phase grep narrowed to runs-on
   lines so comments cannot false-fail.
3. REQ-ci-1 amended in deltas/ci.md; jobs.guard row updated in the
   materialization.
4. Full swift test + lint; evidence recorded per REQ-core-58.
5. specsync change check --commit, scoped human review (ask Leif first),
   ship.

## Out of scope

- The public visibility switch (its own future change; hosted-only then).
- The Grok round-3 dogfood re-test.

## Steps

1. Edit release.yml + ci.yml guard; amend REQ-ci-1 delta.
2. rg-verify both guard phases in-tree; swift test + lint; evidence.
3. specsync change check --commit; review (ask Leif first); ship.

## Risks

- Release builds move back to the trusted CI Mac: accepted by Leif while the
  repository is private (no stranger-authored code runs on it).
- The exhausted Actions budget blocks any hosted job (observed live), so the
  guard itself must run self-hosted or CI cannot pass at all.

## Constraints consulted

- REQ-ci-1 two-phase policy and the Grok-audit guard (the check being
  amended, not removed).
- PR #107 run 48339889475: hosted jobs refuse to start under the budget.
