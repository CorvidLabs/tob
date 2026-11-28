# Lesson bundle: quest-spec-layout-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Quest-spec-layout-1
- **Kind**: Documentation
- **Paths**: specs/quest/quest.spec.md
- **Acceptance**: specs/quest/quest.spec.md keeps its canonical layout (## Public API after ## Purpose with ### Exported Functions / ### Exported Types at h3, ## Error Cases at its own h2) while the removed-API rows stay deleted: no isValidWorker row, the QuestError description without 'invalid worker', no invalidWorker error row; rg -n 'isValidWorker|invalidWorker' specs/quest matches only invariant 4.

## Evidence

- Verification commit: `c0ce3fba86053a8319b9c578ead6181582de9b63`
- Base commit: `9735f1106c79a59370737d7e96f7bcd23e0876b1`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

# Context

corvid-agent tob#58 fourth round @ 9735f11: the materializer appended the
rewritten Public API section instead of replacing it in place, breaking the
spec structure (Error Cases demoted to h4, Public API below Change Log). This
docs change restores the aac1b6c layout minus the three removed-API rows.
The in-place materializer behavior is a SpecSync bug to report to Leif.

## From the change's testing.md

# Testing

Spec-only. Evidence: `grep -n "^#" specs/quest/quest.spec.md` shows the canonical layout (## Public API at l.20 with ### Exported Functions / ### Exported Types at h3, ## Error Cases at its own h2 at l.101); `rg -n "isValidWorker|invalidWorker" specs/quest` matches only invariant 4; tests 326/0 unaffected (spec-only).

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
