---
change: quest-writes
artifact: testing
---

# Testing

## What must be tested

- **Concurrency (the point of q-2):** a real two-writer race — two async tasks
  appending to the same `handoff.md` / doing `sub-done` on the same quest through the
  real `QuestStore` API; both writes must land. Repeated runs (at least 10) to catch
  interleavings.
- **No debris:** after a run, the quests root contains no `.tmp-*` files; `list`
  ignores dotfiles/lock files.
- **Blocked:** `block` → status `blocked` + reason visible in `handoff`/`loop`/`list`;
  `done` clears it. Unknown id → plain non-zero error.
- **Side-quest subs:** `sub` on a side quest creates the sub; the sibling quest's
  files are byte-identical before/after.
- **`loop --json`:** output decodes with `JSONDecoder`; fields match the record files;
  unknown id → non-zero; plain `loop` output unchanged.
- **Back-compat:** a fixture copied from a real pre-change record (q-2's own
  `quest.md`) reads back with identical goal/status/kind via the new code.
- **Existing suite:** full `swift test` stays green (121+ tests today).

## Environment

- Local only; tests use a temp-directory quests root, never `~/.tob/quests`.
- Swift 6 strict concurrency; tests avoid raw `Thread` where `TaskGroup` works.

## Results

_(appended as runs complete)_

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| _(filled at verification time)_ | |