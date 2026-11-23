---
change: quest-writes
artifact: plan
---

# Plan

## Approach

All changes are in `Sources/TobKit/Quest.swift` (+ tests, docs, changelog):

1. **Atomic writes:** a private helper writes content to `<target>.tmp-<pid>-<rand>`
   in the same directory, then `rename(2)`s it over the target. Every quest-record
   write (quest.md, handoff.md, subquests/*.md, ledger if touched) goes through it.
2. **Locking:** `FileHandle`-based exclusive `flock` on `<TOB_QUESTS>/.lock` wrapped
   in a scoped helper; taken for multi-file operations (create quest, sub, sub-done,
   done, block, log append). Single-file reads stay lock-free.
3. **Blocked status:** `tob quest block <id> <reason>` sets `status: blocked` and a
   `blocked_reason:` line in frontmatter (quest or subquest); `done`/`sub-done`
   clear it. `handoff`/`loop`/`list` render the reason. `QuestStatus.blocked`
   already exists in the enum.
4. **Side-quest subs:** drop the quest-only restriction in `sub`; subs live under
   the side quest's own directory. `handoff`/`loop` treat side-quest subs the same.
5. **`loop --json`:** a `Codable` snapshot struct, printed with
   `JSONEncoder(outputFormatting: [.prettyPrinted, .sortedKeys])`.
6. Tests in `Tests/TobKitTests/QuestTests.swift` using a temp root
   (`TOB_QUESTS`-equivalent injected root), including a real two-thread concurrent
   log-append test (join both threads, assert both lines exist).

## Out of scope

- No dependencies between subquests, no auto-dispatch, no quest↔chough binding.
- No migration or rewrite of `~/.tob/quests/*` (q-1…q-6 stay byte-identical).
- No new storage format; markdown layout unchanged.
- No changes to `docs/QUEST.md`'s loop semantics beyond the new flag/subcommand.

## Steps

1. Quest.swift: atomic-write helper + flock helper (pure additions).
2. Route every existing write through the helpers (behavior-preserving).
3. Add `block` subcommand + `blocked_reason` field + rendering.
4. Allow `sub` on side quests.
5. Add `loop --json` with the snapshot struct.
6. Tests: atomicity/concurrency, blocked, side subs, JSON, old-file compatibility
   (fixture copied from a real record, asserted unchanged on read).
7. `docs/QUEST.md` command list + CHANGELOG fragment.

## Risks

- flock on a `.lock` file inside the quests root could confuse `tob quest list`
  globbing — mitigated by filtering dotfiles in directory listings.
- Concurrent-append semantics for `handoff.md`: under the lock, read-modify-write
  is safe; document that hand-editing by humans bypasses the lock.
- A killed process between temp-write and rename leaves a `.tmp` file — acceptable
  (same-dir rename is atomic; next successful write replaces nothing; list filters).

## Constraints consulted

- TOB-5 (local only): flock/rename are local filesystem operations.
- TOB-2/TOB-6 (loud failures): lock or rename failure throws a plain
  `QuestError`-style message, non-zero exit.
- Swift 6 strict concurrency: `flock` scoped helper must be Sendable-safe; tests
  use structured concurrency (`async let`/`TaskGroup`) rather than raw `Thread`
  where possible.
- q-2 is the tracked side quest for this work; its goal text matches the
  acceptance criteria here.