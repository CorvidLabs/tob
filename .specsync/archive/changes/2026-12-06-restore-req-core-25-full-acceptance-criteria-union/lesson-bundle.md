# Lesson bundle: restore-req-core-25-full-acceptance-criteria-union

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Restore-req-core-25-full-acceptance-criteria-union
- **Kind**: BugFix
- **Specs**: core
- **Paths**: specs/core/requirements.md
- **Acceptance**: REQ-core-25 keeps its full AC set: the seat-list/unknown-harness/env-binding lines from main plus the TOB_SEATS-override, unknown-provider and onboard-template lines from this PR's two shipped changes, merged and deduped

## Evidence

- Verification commit: `9dc84760b3e08f351397f8d2b6ef15586b12139e`
- Base commit: `8c8d9dd4996759d50b6995516247699df1cf604d`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Two shipped changes in this PR each replaced REQ-core-25 with their own AC
list, and the second one dropped the AC the requirement carried before. The
canonical requirement at head lost the seat-list, unknown-harness and
env-binding criteria (and the TOB_SEATS regression lines). This change restores
the union of all approved criteria in one block, exactly as the reviewer
specified — no new criteria, only already-approved wording merged and deduped.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-25 | Canonical AC set restored (spec text at head matches the union delta); specsync check green with 100% LOC coverage | pass |

The AC lines are backed by the tests already shipped in this PR: SeatsConfigTests +
HarnessRealPathTests (override + refusal), OnboardTests (template load, roster
resolve, never-overwrite), TobCommandTests (seat list, unknown harness).

## Where these lessons go

- `specs/core/context.md`
