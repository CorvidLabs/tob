---
change: quest-writes
artifact: tasks
---

# Tasks

| # | Task | Owner | Done when |
|---|------|-------|-----------|
| 1 | Atomic-write helper (`write-temp` → `rename`) + scoped exclusive `flock` helper in `Quest.swift` | flint | helpers exist, all existing write paths route through them, existing tests still pass |
| 2 | `tob quest block <id> <reason>` sets `blocked` + reason on quest or subquest; `done`/`sub-done` clear it; `handoff`/`loop`/`list` render the reason | flint | CLI round-trip works; rendering shows reason |
| 3 | `tob quest sub` accepted on side quests | flint | sub appears under the side quest; other quests untouched |
| 4 | `tob quest loop <id> --json` prints the snapshot object; never starts an agent | flint | strict-decodable JSON matching the record files |
| 5 | Tests: concurrent log-append (two async tasks, both lines land), blocked flow, side-quest subs, JSON shape, old-record compatibility fixture | flint | all pass under `swift test` |
| 6 | `docs/QUEST.md`, CHANGELOG fragment | flint | docs match the shipped CLI |
| 7 | Orchestrator re-verification: full `swift test`, concurrency test re-run, real `~/.tob/quests` untouched, unscoped `specsync check` exit 0 | orchestrator | evidence table rows written from real runs |