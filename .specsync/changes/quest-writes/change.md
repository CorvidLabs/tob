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

- Two agents can run 'tob quest log/sub/sub-done' against the same quest concurrently without losing either write: every write is write-to-temp-then-atomic-rename and multi-file operations take an exclusive flock on a lock file under TOB_QUESTS; 'tob quest loop <id> --json' prints machine-parseable JSON (id, kind, goal, status, open subquests with worker) without starting a process; 'tob quest sub' works on a side quest; 'tob quest block <id> <reason>' sets status blocked with a visible reason, cleared by done/sub-done; existing records under ~/.tob/quests read unchanged (no migration); swift test passes (133 tests, 0 failures) with new tests for the race, debris, blocked, side subs, JSON and back-compat

## No-spec Rationale

Not applicable
