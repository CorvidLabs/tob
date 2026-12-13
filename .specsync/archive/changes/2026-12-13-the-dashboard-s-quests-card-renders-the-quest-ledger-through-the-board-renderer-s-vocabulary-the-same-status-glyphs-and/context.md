---
change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
artifact: context
---

# Context

# Context

q-18-4 completes criterion TOB-18: q-18-1 (PR #148) delivered the shared renderer
and quest list; q-18-3 (PR #150) put the agent surfaces on the same vocabulary.
This change adds the dashboard's quests card on the same vocabulary, which also
delivers q-16-1 of the dashboard mission control quest. Constraints: the page's
esc() seam for all dynamic text, card absent when no quests, collect pass reads
the same quest root as tob quest list, other cards unchanged. Lessons: delta
sub-headings must be #### (level 4); keep the renderer pure; golden pins.
