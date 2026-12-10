---
change: quest-worker-wording-names-any-configured-seat
artifact: plan
---

# Plan

## Approach

1. Delta: the one worker clause, built from the current canonical block.
2. WordingDriftTests: pin that REQ-core-18's worker clause names seats the
   shipped help names (and never "flint").

## Out of scope

- Any behavioural change: the commands already resolve any configured seat.

## Steps

1. Delta + pin; full suite; lint; check --commit; review (ask Leif first);
   ship.

## Constraints consulted

- Worker bonsai's evidence (t1sr, 2026-12-10): the exact stale line and the
  shipped help text at Quest.swift:85 / TobKit/Quest.swift:18.
- The re-baseline lesson: delta built from CURRENT canonical text.
- Grok round-4 note (stale REQ-core-18) in
  _report-facts/tob-state-report-2026-12-10.md §5.2.

## Risks

- None behavioural; wording-only.
