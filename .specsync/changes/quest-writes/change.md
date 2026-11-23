---
id: quest-writes
state: implementing
type: feature
base_commit: 2e26b368359f5378bbbb570bbf38caa1d681f605
---

# Quest-writes

## Intent

quest-writes

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Two agents can run 'tob quest log/sub/sub-done' against the same quest concurrently without losing either write: every write is a write-to-temp-then-atomic-rename, and multi-file operations take an exclusive lock on a lock file under TOB_QUESTS; the new 'tob quest loop --json' prints machine-parseable JSON (goal, side flag, status, open subquests with worker fields) without starting any process; 'tob quest sub' works on a side quest as well as a quest; a quest or subquest can carry status 'blocked' with a reason line, set via 'tob quest block <id> <reason>' and visible in handoff/loop/list output; existing quest records under ~/.tob/quests read unchanged by the new code (q-1 stays done, q-2..q-6 stay waiting); swift test passes with new tests covering concurrent writes, JSON output, side-quest subs, and blocked status

## No-spec Rationale

Not applicable
