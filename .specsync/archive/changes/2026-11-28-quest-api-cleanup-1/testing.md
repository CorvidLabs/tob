---
change: quest-api-cleanup-1
artifact: testing
---

# Testing

Spec-only: `rg -n "isValidWorker|invalidWorker" specs/quest` matches only the
invariant-4 text after this change; `rg` over Sources/Tests matches nothing.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| Spec cleanup | `rg -n "isValidWorker|invalidWorker" specs/quest` after this change matches only the invariant-4 sentence (which declares the removal); `rg` over Sources/ and Tests/ matches nothing (agent-safety-1 removed the symbols; 326/0). |
