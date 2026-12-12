# SpecSync deltas: sub-headings inside a requirement block must be `####` (level 4)

Date: 2026-12-12 · Change: q-18-1 board renderer (TOB-18, REQ-core-board-1/2/3) · PR #148

## Symptom
Every `specsync change check --commit` appended a duplicate copy of the change's
requirement blocks to `specs/core/requirements.md` (AC count grew 8 → 47 over six
runs), and `specsync change ship` always failed with "verification evidence is
stale for the current tree" / "verification commit does not contain the change's
work". No delta operation (`## Added` vs `## Modified`), re-approval, or send-back
converged. Looked exactly like a tool state-machine bug.

## Root cause (read from the spec-sync 6.4.2 source)
- A delta item's content runs from its `### REQUIREMENT <id>` marker to the next
  `##`/`### REQUIREMENT`/`### SPEC SECTION` marker — so any sub-heading inside the
  requirement (Acceptance Criteria, Source) is part of the declared content.
- The applier writes that whole content into the spec.
- The "already applied?" comparator reads the block out of the spec as "heading
  through the next heading **at level ≤ 3**" (`markdown_block_range`). A
  `### Acceptance Criteria` or `### Source` sub-heading therefore ENDS the block,
  and the comparator compares prose-only against prose+sub-blocks → mismatch →
  "cannot add existing block with different content" → re-append on every check.
- Successful archived deltas in this repo use `#### Acceptance Criteria` and
  `#### Source` (level 4 does not terminate a level-3 block). The delta
  validator only requires the literal text "Acceptance Criteria" and a SHALL —
  it does not enforce the heading level, so the mistake passes validation.

## Fix
Use `####` for every sub-heading inside a `### REQUIREMENT` block, in the delta
AND in the materialized spec. Then `check` is idempotent (byte-stable), the
record commit stops touching the spec, verification matches HEAD, and ship
succeeds.

## Repair trail on q-18-1 (all recorded through specsync with relayed-claim
citations to Leif's pi-chat yes, 2026-12-12 ~17:36Z, plus his "I need spec-sync
to be perfect going out" authorizing the root-cause repair):
1. requirements.md rebuilt: one trio per requirement, `####` sub-headings, all
   duplicate blocks removed (commit `87acfb22` materialize, `8113d2dc` record).
2. Delta rewritten to `## Modified` with `####` sub-headings; re-approved (the
   tool's own rebase-approval flow; wording byte-identical to the reviewed text).
3. `check --commit` → stable; `review` (pass, relayed) → `ship` → archived
   (`ff083b19`), pushed, PR #148 Archive job green.

## Lesson
When a specsync loop appends duplicates and swears verification is stale, check
the sub-heading LEVELS in the delta before suspecting the tool. `###` inside a
requirement block is a trap that validates fine and never converges.