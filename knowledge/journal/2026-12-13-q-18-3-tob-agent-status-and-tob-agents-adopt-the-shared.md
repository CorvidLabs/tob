---
id: 2026-12-13-q-18-3-tob-agent-status-and-tob-agents-adopt-the-shared
title: "q-18-3: tob agent status and tob agents adopt the shared…"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-13
time: 2026-12-13T01:49:32Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-12-tob18-agent-vocabulary.md
  - .specsync/archive/changes/2026-12-13-tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels/
record: .chough/archive/sessions/2026-12-12-tob18-agent-vocabulary.md
actor:
  - terminal: t1t7
---
# q-18-3: tob agent status and tob agents adopt the shared…

q-18-3: tob agent status and tob agents adopt the shared board-renderer vocabulary (TOB-18): state glyphs + labels, tree/tabular alignment via BoardRenderer, never color-only; completes the criterion's remaining two commands after q-18-1's quest list slice (PR #148)

Why: 0xLeif decided "Scope approval (definition approval) for q-18-3's SpecSync change: REQ-core-board-4 — agent surfaces adopt the shared board vocabulary (glyph+label, never color-only, ascii path never carries ANSI, byte-stable, JSON/exit codes unchanged).

Verified: Ran swift test --filter TobCommandTests --filter AgentsLiveTests for TC-core-board-agent-vocabulary: passed (exit 0).

Read more: [the story](../../.chough/archive/sessions/2026-12-12-tob18-agent-vocabulary.md) · [the archived change](../../.specsync/archive/changes/2026-12-13-tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels/)
