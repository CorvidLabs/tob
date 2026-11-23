---
change: quest-writes
artifact: requirements
---

# Requirements

This change modifies one requirement and adds one, both in the core module
(`specs/core/requirements.md`):

## Modified — REQ-core-18 (`tob quest`)

The existing requirement gains, without losing anything it already says:

- Every quest-record write SHALL be safe against concurrent `tob quest` processes:
  each write goes to a temp file and is moved into place with an atomic rename, and
  any operation touching more than one file SHALL hold an exclusive lock on a lock
  file under `TOB_QUESTS` for the operation's duration.
- `sub` SHALL work on a side quest as well as on a quest (a side quest still SHALL
  NOT change any other quest).
- A quest or subquest SHALL be able to carry the status `blocked` with a reason,
  set by `tob quest block <id> <reason>`, shown in `handoff`, `loop`, and `list`
  output, clearable with `done`/`sub-done` as today.

## Added — REQ-core-23 (`tob quest loop --json`)

`tob quest loop <id> --json` SHALL print one JSON object describing the quest: id,
kind (`quest`/`side`), goal, status, and the open subquests with their worker and
status fields. It SHALL NOT start an agent (same as plain `loop`), and SHALL fail
with a plain non-zero message for an unknown id.

## Acceptance criteria (change-level)

- Two concurrent writers to the same quest record both land (no lost update).
- Multi-file operations serialize on the lock; a killed process leaves no `.tmp`
  debris in the records tree.
- `loop --json` output parses with a strict JSON decoder and matches the record files.
- `sub` on a side quest creates a sub under the side quest and leaves other quests
  untouched.
- `block` sets status + reason; `handoff`/`loop`/`list` show it; `done` clears it.
- Existing `~/.tob/quests` records (q-1…q-6) read unchanged — no migration.