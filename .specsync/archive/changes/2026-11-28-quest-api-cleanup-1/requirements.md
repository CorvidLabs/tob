---
change: quest-api-cleanup-1
artifact: requirements
---

# Requirements

specs/quest/quest.spec.md SHALL NOT document the removed Quest.isValidWorker /
QuestError.invalidWorker API; `rg -n "isValidWorker|invalidWorker" specs/quest`
SHALL match only invariant 4.
