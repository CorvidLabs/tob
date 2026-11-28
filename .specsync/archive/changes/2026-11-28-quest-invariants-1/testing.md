---
change: quest-invariants-1
artifact: testing
---

# Testing

Spec-only change: verified by inspection against Quest.swift's actual behavior
(atomic writes, .lock usage, pointer records — unchanged by agent-safety-1;
worker validation removed by agent-safety-1 and covered by its tests, 326/0).
`git diff main -- specs/quest/quest.spec.md` shows only the Invariants section
gaining invariant 4 and restoring 1-3.
