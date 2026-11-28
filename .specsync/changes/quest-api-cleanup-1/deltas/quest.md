---
change: quest-api-cleanup-1
module: quest
---

# Deltas — quest

## Modified

### SPEC SECTION Public API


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


#### Exported Types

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


#### Error Cases

| Condition | Behavior |
|-----------|----------|
| Unknown quest id | `QuestError.unknownQuest` |
| Unknown subquest id | `QuestError.unknownSubquest` |
| Sub not in quest | `QuestError.subNotInQuest` |
| Unreadable quest/subquest file | `QuestError.unreadableQuestFile` / `unreadableSubquestFile` |
| Invalid blocked reason | `QuestError.invalidBlockedReason` |
| Lock failure / write failure | `QuestError.questLockFailed` / `questWriteFailed` |
