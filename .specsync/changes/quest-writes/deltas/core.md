# Delta — core

Fixes side quest q-2 and small quest-CLI gaps approved by Leif in the orchestrator
interview (2026-11-23): concurrent `tob quest` writers could lose writes (plain
read-modify-write on markdown), side quests could not take subquests, `blocked` had
no CLI path or reason, and `loop` had no machine-readable output. Storage layout and
existing records stay unchanged (q-1…q-6 read as-is).

## Modified

### REQUIREMENT REQ-core-18

`tob quest` SHALL store one goal per quest under `TOB_QUESTS` (default `~/.tob/quests`).
Subcommands are `new`, `side`, `sub`, `list`, `handoff`, `loop`, `log`, `done`,
`sub-done`, and `block`. Every write of a quest record SHALL be atomic (write to a
temp file, then rename over the target), and any operation touching more than one
record file SHALL hold an exclusive lock on a lock file under `TOB_QUESTS` for the
operation's duration, so concurrent `tob quest` processes never lose a write.
`sub` SHALL work on a side quest as well as on a quest; a side quest still SHALL NOT
change any other quest. A quest or subquest SHALL carry status `blocked` with a
reason, set by `tob quest block <id> <reason>`, rendered by `handoff`, `loop`, and
`list`, and cleared by `done`/`sub-done`. `loop` SHALL print the goal and the open
subquests until the quest is done, and SHALL NOT start an agent. A subquest records
its worker as `qwen`, `flint`, or `none`. Satisfies TOB-1, TOB-2, TOB-5, and TOB-8.

Acceptance Criteria:
- Two concurrent writers to the same quest record both land; no lost update.
- The quests root holds no `.tmp-*` debris after runs; listings ignore dotfiles.
- `tob quest block <id> <reason>` sets status `blocked` with the reason; `handoff`,
  `loop`, and `list` show it; `done`/`sub-done` clear it; unknown id exits non-zero
  with a plain message.
- `tob quest side` creates a second record and leaves the first quest's goal and
  status unchanged.
- `tob quest sub` works on a side quest; other quests' files are byte-identical.
- `tob quest loop` prints `GOAL` or `SIDE` and each open subquest, and does not start
  a process.
- Records written by previous versions read unchanged (no migration).

## Added

### REQUIREMENT REQ-core-23

`tob quest loop <id> --json` SHALL print one JSON object describing the quest: id,
kind (`quest` or `side`), goal, status, and the open subquests with their worker and
status fields. It SHALL NOT start an agent. An unknown id SHALL exit non-zero with a
plain message.

Acceptance Criteria:
- Output decodes with a strict JSON decoder and matches the record files.
- Plain `loop` output is unchanged.
- Unknown id exits non-zero with a plain message.