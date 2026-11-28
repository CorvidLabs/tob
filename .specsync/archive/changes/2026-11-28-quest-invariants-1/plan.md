# Plan — quest-invariants-1

## Approach
Spec-only fix: restore the three quest invariants that agent-safety-1's
Invariants-section delta replaced and add the zero-built-in-worker rule as
invariant four (corvid-agent tob#58 third-round blocker).

## Out of scope
Any source change; the agent-safety-1 archive record (immutable, annotated).

## Steps
Write the full four-invariant Invariants section into specs/quest/quest.spec.md,
history fragment, check, review, PR.

## Risks
None beyond spec text accuracy; verified against Quest.swift's actual behavior.

## Constraints consulted
corvid-agent review of tob#58 @ ddd3bf9 (blocker); agent-safety-1 archive.
