---
change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
artifact: plan
---

# Plan

## Approach

# Plan

## Approach
Red-first: pin the quests card's glyph+label rendering, absence when the ledger is
empty, escaping, and the unchanged page; then wire the collect pass + card render
through the shared renderer's vocabulary.

## Out of scope
Any other dashboard card; quest mutation; the ASCII degradation question for HTML
(the page is browser-rendered, emoji are safe; pinned as-is).

## Steps
1. chough next; read specs/dashboard/requirements.md patterns (REQ-dashboard-5 is
   the model card).
2. Red pins in DashboardTests; implement; suite + lint; evidence rows; commit (no push).

## Risks
Quest ledger parsing duplicates Quest.swift logic — reuse TobKit's quest reading,
do not re-parse.

## Constraints consulted
REQ-dash-2/REQ-dash-4 (extension-only clause); REQ-core-board-1/4 vocabulary.
