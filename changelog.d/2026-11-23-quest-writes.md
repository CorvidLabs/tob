# Changelog — quest-writes: concurrent-safe `tob quest` writes, `block`, side-quest subs, `loop --json`

- **Fixed**: `tob quest` writes are now atomic and concurrency-safe — every quest-record
  write goes to a temp file (`<target>.tmp-<pid>-<rand>`) in the same directory and is renamed
  over the target, and multi-file operations (`new`, `side`, `sub`, `sub-done`, `done`,
  `block`, `log`) hold an exclusive lock on `<TOB_QUESTS>/.lock` for the operation's duration,
  so concurrent agents can no longer lose a write.
- **Added**: `tob quest block <id> <reason>` sets status `blocked` plus a `blocked_reason:`
  line on a quest or subquest; `done`/`sub-done` clear it, and `handoff`, `loop` and `list`
  render the reason.
- **Added**: `tob quest sub` now works on side quests as well as quests, and `tob quest
  loop <id> --json` prints one pretty-printed, sorted-keys JSON object
  `{id, kind, goal, status, open_subquests:[{id, goal, worker, status}]}` without starting a
  process; an unknown id exits non-zero with a plain message.

Refs: quest-writes (q-2 concurrent-safe quest writes).
