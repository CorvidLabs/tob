# Plan — quest-api-cleanup-1

## Approach
Spec-only cleanup: delete the two rows that still document the removed
`Quest.isValidWorker` / `QuestError.invalidWorker` API (Public API table,
Error table), per corvid-agent's tob#58 fourth-round finding.

## Out of scope
Source changes; the agent-safety-1 and quest-invariants-1 archives.

## Steps
Delta removes the rows; re-materialize; verify `rg` matches only invariant 4;
review; PR.

## Risks
None; the rows describe symbols that no longer exist.

## Constraints consulted
corvid-agent tob#58 review @ aac1b6c; quest-invariants-1 (invariant 4).
