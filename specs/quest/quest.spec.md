---
module: quest
version: 1
status: draft
files:
  - Sources/TobKit/Quest.swift
db_tables: []
depends_on: []
---

# Quest

## Purpose

The `tob quest` store: one goal an agent pursues, the side quests beside it, and the
subquests that let a single agent reset its context and resume. Records live under
`$TOB_QUESTS` (default `~/.tob/quests`), one directory per quest with `quest.md`,
`handoff.md` and `subquests/<sub>.md`.

## Invariants

1. Every write of a quest record is atomic (write to temp file, then rename over the target).
2. Every operation that touches more than one record file holds an exclusive lock on
   `<TOB_QUESTS>/.lock` for the operation's duration; single-file reads stay lock-free.
3. A quest is a pointer record, not a second ledger: it keeps the quest's own state and never
   a copy of an agent's context.
4. The quest store has zero built-in worker names: `Quest.isValidWorker` and the
   `invalidWorker` error (which accepted only `qwen`, `flint`, or `none`) are removed;
   a subquest worker is any configured seat name from the one seats config
   (`~/.config/tob/tob.toml`, `TOB_SEATS` override), and `tob agent <name> do quest <id>`
   resolves the assigned worker onto that seat, refusing an unknown seat with a plain
   message naming the seats file.

## Behavioral Examples

### Scenario: Quest creation

- **Given** a quests root
- **When** `newQuest` runs with a goal and kind
- **Then** the quest record is created with a fresh id and status

### Scenario: Side quest does not replace the main quest

- **Given** a running quest
- **When** a side subquest is added
- **Then** the first quest keeps its goal, kind and status

### Scenario: Loop

- **Given** a quest with open subquests
- **When** `loopLine` / `loopJSON` run
- **Then** the loop prints the goal and open subquests without starting an agent

## Dependencies

### Consumes

- None (file store under `$TOB_QUESTS`).

### Consumed By

| Module | What is used |
|--------|-------------|

## Change Log

| Date | Author | Change |
|------|--------|--------|
| 2026-11-27 | agent (q5-spec-ownership) | Created the quest module spec for `Sources/TobKit/Quest.swift` (quest q-5 spec ownership; change `quest-q-5-give-tob-swift-source-files-one-owning-spec-so-the-unscoped-specsync-check-exits-0`). |

## quest module

- `Sources/TobKit/Quest.swift` — quest module spec `specs/quest/quest.spec.md` covering the
  quest store surface: quests root, quest/subquest file URLs, create/read/list/handoff/loop/
  log/done/block, markdown renderers and the loop snapshot.

