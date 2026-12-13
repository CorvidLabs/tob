---
id: 2026-12-13-q-18-4-the-dashboard-s-quests-card-renders-the-quest-ledger
title: "q-18-4: the dashboard's quests card renders the quest ledger through…"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-13
time: 2026-12-13T05:20:07Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-13-tob18-dashboard-quests-card.md
  - .specsync/archive/changes/2026-12-13-the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and/
record: .chough/archive/sessions/2026-12-13-tob18-dashboard-quests-card.md
actor:
  - terminal: t1t7
---
# q-18-4: the dashboard's quests card renders the quest ledger through…

q-18-4: the dashboard's quests card renders the quest ledger through the board renderer's vocabulary (TOB-18) — same glyph+label/status mapping as quest list and the agent surfaces, HTML-escaped, absent when no quests; delivers q-16-1's quests card piece too

Why: 0xLeif decided "Scope approval (definition approval) for q-18-4's SpecSync change: REQ-dashboard-6 — the dashboard's Quests card renders the quest ledger through the shared board vocabulary (glyph+label matching tob quest list byte-identically, absent when empty, esc()-escaped, page otherwise unchanged).

Verified: Ran swift test --filter DashboardTests for TC-dashboard-quests-card: passed (exit 0).

Read more: [the story](../../.chough/archive/sessions/2026-12-13-tob18-dashboard-quests-card.md) · [the archived change](../../.specsync/archive/changes/2026-12-13-the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and/)
