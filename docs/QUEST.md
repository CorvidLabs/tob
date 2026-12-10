# Tob quests

`tob quest` keeps one goal per quest, with side quests beside it and subquests that let one agent reset its context and resume.

## Running

- `tob quest new "<goal>"` — create a quest with the given goal; prints its id, e.g. `q-1`.
- `tob quest side "<goal>"` — create a side quest; prints its id. A side quest does not change any other quest.
- `tob quest sub <quest-id> <goal> [--worker qwen|bonsai|none]` — add a subquest to a quest (a side quest too); prints its id, e.g. `q-1-1`. The worker is a seats-config seat name (or `none`).
- `tob quest loop <quest-id> [--json]` — print the goal and open subquests until the quest is done; `--json` prints one machine-readable JSON object.
- `tob quest block <id> <reason>` — mark a quest or subquest `blocked` with a reason; `done`/`sub-done` clear it.

## Loop

`tob quest loop <quest-id>` prints the goal (`GOAL <id> <goal>`, or `SIDE <id> <goal>` for a side quest) and the open subquests, then stops when the quest is done. It does not start an agent.

`tob quest loop <quest-id> --json` prints one pretty-printed, sorted-keys JSON object: `{id, kind, goal, status, open_subquests:[{id, goal, worker, status}]}`. It never starts a process, and an unknown id exits non-zero with a plain message.

## Blocked

`tob quest block <id> <reason>` sets status `blocked` plus a `blocked_reason:` line on the quest or subquest, and `handoff`, `loop` and `list` render the reason.

## Records

Quest records live under `TOB_QUESTS`, default `~/.tob/quests`.

Every quest-record write is atomic: content goes to a temp file (`<target>.tmp-<pid>-<rand>`) in the same directory and is renamed over the target. Multi-file operations (`new`, `side`, `sub`, `sub-done`, `done`, `block`, `log`) hold an exclusive lock on `<TOB_QUESTS>/.lock` for the operation's duration, so concurrent agents cannot lose a write. Single-file reads stay lock-free, and listings skip dotfiles and temp debris.
