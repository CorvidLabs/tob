---
id: quest-spec-layout-1
state: verifying
type: documentation
base_commit: 9735f1106c79a59370737d7e96f7bcd23e0876b1
---

# Quest-spec-layout-1

## Intent

quest-spec-layout-1

## Affected Canonical Specs

- None

## Acceptance Criteria

- specs/quest/quest.spec.md keeps its canonical layout (## Public API after ## Purpose with ### Exported Functions / ### Exported Types at h3, ## Error Cases at its own h2) while the removed-API rows stay deleted: no isValidWorker row, the QuestError description without 'invalid worker', no invalidWorker error row; rg -n 'isValidWorker|invalidWorker' specs/quest matches only invariant 4.

## No-spec Rationale

The quest spec layout fix (restore canonical section order, delete three removed-API rows) is a docs-level correction to the spec file itself. The semantic delta materializer cannot express in-place h3 subsection edits (it appends a rewritten copy instead — observed twice, corvid-agent tob#58 fourth round); the canonical layout with rows deleted IS the intended final state, recorded here with the spec file as the delivered artifact.
