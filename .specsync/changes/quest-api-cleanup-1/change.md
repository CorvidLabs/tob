---
id: quest-api-cleanup-1
state: implementing
type: feature
base_commit: aac1b6c954874e1c4e6ddf868899e0239c351e2d
---

# Quest-api-cleanup-1

## Intent

quest-api-cleanup-1

## Affected Canonical Specs

- `quest`

## Acceptance Criteria

- specs/quest/quest.spec.md no longer documents the removed API: the Public API table row for Quest.isValidWorker and the Error table row for QuestError.invalidWorker are deleted; rg -n 'isValidWorker|invalidWorker' specs/quest matches only invariant 4 (which states their removal). No source changes.

## No-spec Rationale

Not applicable
