# Lesson bundle: quest-api-cleanup-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Quest-api-cleanup-1
- **Kind**: Feature
- **Specs**: quest
- **Paths**: specs/quest/quest.spec.md
- **Acceptance**: specs/quest/quest.spec.md no longer documents the removed API: the Public API table row for Quest.isValidWorker and the Error table row for QuestError.invalidWorker are deleted; rg -n 'isValidWorker|invalidWorker' specs/quest matches only invariant 4 (which states their removal). No source changes.

## Evidence

- Verification commit: `f5681ec2e7e9133faed6f605e57d95413abeaeab`
- Base commit: `aac1b6c954874e1c4e6ddf868899e0239c351e2d`
- Verified by: `specsync check --spec quest`

## From the change's context.md

# Context

corvid-agent tob#58 review @ aac1b6c: the spec still documents the removed
isValidWorker/invalidWorker API (Public API table line 50, Error table line 109)
while invariant 4 declares it gone. Remove the rows.

## From the change's testing.md

# Testing

Spec-only: `rg -n "isValidWorker|invalidWorker" specs/quest` matches only the
invariant-4 text after this change; `rg` over Sources/Tests matches nothing.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| Spec cleanup | `rg -n "isValidWorker|invalidWorker" specs/quest` after this change matches only the invariant-4 sentence (which declares the removal); `rg` over Sources/ and Tests/ matches nothing (agent-safety-1 removed the symbols; 326/0). |

## Where these lessons go

- `specs/quest/context.md`
