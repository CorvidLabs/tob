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

## Public API

### Exported Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `Quest.questsRoot(env:home:)` | env, home | URL | Resolved quests root (`$TOB_QUESTS` or `~/.tob/quests`). |
| `Quest.questFileURL(root:id:)` | root, id | URL | Quest record path. |
| `Quest.handoffFileURL(root:id:)` | root, id | URL | Handoff note path. |
| `Quest.subquestDirURL(root:questId:)` | root, questId | URL | Subquest directory path. |
| `Quest.subquestFileURL(root:questId:subId:)` | root, questId, subId | URL | Subquest record path. |
| `Quest.newQuest(root:goal:kind:now:)` | root, goal, kind, now | Quest | Creates a quest record. |
| `Quest.addSubquest(root:questId:goal:worker:)` | root, questId, goal, worker | Subquest | Adds a subquest. |
| `Quest.loadQuest(root:id:)` | root, id | Quest | Loads one quest. |
| `Quest.listQuests(root:)` | root | [Quest] | Lists quests. |
| `Quest.subs(of:)` | questId, root | [Subquest] | Lists subquests of a quest. |
| `Quest.loadSub(questId:subId:root:)` | questId, subId, root | Subquest | Loads one subquest. |
| `Quest.handoff(root:questId:)` | root, questId | QuestHandoff | Builds the handoff view. |
| `Quest.loopLine(root:questId:)` | root, questId | String | One loop line. |
| `Quest.log(root:questId:note:now:)` | root, questId, note, now | String | Appends a dated log line. |
| `Quest.loopJSON(root:questId:)` | root, questId | String | Loop JSON payload. |
| `Quest.loopSnapshot(root:questId:)` | root, questId | QuestLoopSnapshot | Loop snapshot. |
| `Quest.setQuestDone(root:questId:)` | root, questId | Void | Marks a quest done. |
| `Quest.subDone(root:questId:subId:)` | root, questId, subId | Void | Marks a subquest done. |
| `Quest.block(root:id:reason:)` | id, reason | Void | Blocks a quest. |
| `Quest.nextQuestID(root:)` | root | String | Next quest id. |
| `Quest.nextSubID(questId:in:)` | questId, in | String | Next sub id. |
| `Quest.withQuestLock<T>(_root:_body:)` | root, body | T | Lock-guarded write. |
| `Quest.iso8601(_ date:)` | date | String | Renders a date as ISO-8601. |
| `Quest.date(from iso:)` | iso | Date? | Parses an ISO-8601 date; nil when unparseable. |
| `Quest.questMarkdown(_ quest:)` | quest | String | Renders the `quest.md` body. |
| `Quest.subquestMarkdown(_ sub:)` | sub | String | Renders the `subquests/<id>.md` body. |

### Exported Types

| Type | Description |
|------|-------------|
| `QuestError` | Typed errors: unknown quest/subquest, sub-not-in-quest, unreadable files, invalid blocked reason, lock/write failures. |
| `QuestKind` | `quest` or `side`. |
| `QuestStatus` | `waiting`, `running`, `done`, `blocked`. |
| `Substatus` | Sub-status vocabulary. |
| `Subquest` | One sub goal with worker, status, terminal, result, blocked_reason. |
| `QuestHandoff` | Quest, open subquests, handoff note, blocked reason. |
| `Quest` | Quest record: id, goal, kind, status, created, handoffNote, blockedReason. |
| `QuestLoopSnapshot` | Loop snapshot: id, kind, goal, status, openSubquests. |
| `QuestLoopSnapshot.OpenSubquest` | Open subquest in the loop snapshot: id, goal, worker, status. |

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
5. Quest and subquest completion never awards XP on its own: a completion pays only when
   tob witnessed that seat's settled turn on that quest (the witnessed-turn rule); a bare
   done records a 0-XP unwitnessed row through the ledger's tob-only writer.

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

## Error Cases

| Condition | Behavior |
|-----------|----------|
| Unknown quest id | `QuestError.unknownQuest` |
| Unknown subquest id | `QuestError.unknownSubquest` |
| Sub not in quest | `QuestError.subNotInQuest` |
| Unreadable quest/subquest file | `QuestError.unreadableQuestFile` / `unreadableSubquestFile` |
| Invalid blocked reason | `QuestError.invalidBlockedReason` |
| Lock failure / write failure | `QuestError.questLockFailed` / `questWriteFailed` |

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

