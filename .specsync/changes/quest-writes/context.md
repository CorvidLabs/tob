---
change: quest-writes
artifact: context
---

# Context

## What led here

`Sources/TobKit/Quest.swift` does read-modify-write on plain markdown files with no
locking, so concurrent `tob quest new/sub/log/sub-done` from several agents can lose a
write. Noticed during the q-1 orchestrator run (2026-11-22/23): one agent owned all
quest writes as a workaround. Leif opened side quest **q-2** for exactly this
("`tob quest` never loses a write when several agents run it at once") and approved
this fix round in a structured interview on 2026-11-23.

## Decisions Leif made (interview, 2026-11-23)

1. **Storage:** keep the per-quest markdown layout unchanged; make every write
   write-temp-then-atomic-rename, and take an exclusive lock (`.lock` under
   `TOB_QUESTS`) for multi-file operations. Humans can still read/edit by hand.
2. **Scope:** q-2 plus small fixes — `sub` allowed on side quests, a `blocked` status
   with a reason (`tob quest block <id> <reason>`), and `loop --json` for agent
   parsing. No bigger overhaul (no dependencies between subs, no quest↔chough
   session binding, no auto-dispatch).
3. **Worker:** the orchestrator (pi) drives the chough lifecycle; Flint writes code.
4. **Migration:** none. Existing records under `~/.tob/quests` must read unchanged
   (q-1 stays done; q-2…q-6 stay waiting). The new code reads old files as-is.

## Constraints a session picking this up needs

- House rule: Swift-first, Swift 6 strict concurrency; the change lives in
  `Sources/TobKit/Quest.swift` (+ `Tests/TobKitTests/QuestTests.swift`).
- `loop` SHALL NOT start an agent (REQ-core-18) — `--json` only changes output format.
- `TOB_QUESTS` env var overrides the quests root (already implemented — keep it).
- Statuses today: `waiting|running|done|blocked` exist in the enum (`QuestStatus`),
  but `blocked` has no CLI path and no reason field; that is part of this change.
- The `docs/QUEST.md` command list must be updated if new subcommands are added
  (`block`, `loop --json`) — docs.md artifact covers that.
- Do not migrate or rewrite `~/.tob/quests/*` records; tests must use a temp root.