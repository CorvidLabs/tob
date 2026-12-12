---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: context
---

# Context

# Context

q-18-3 completes criterion TOB-18's remaining two commands. q-18-1 (PR #148)
delivered the shared renderer (Sources/TobKit/BoardRenderer.swift, BoardStatus
glyphs/labels/color) and wired quest list. This change adopts the same vocabulary
in the agent surfaces. Constraints: renderer purity (REQ-core-board-3), never
color-only, byte-stable renders, JSON/exit codes unchanged. Dead end to respect:
ASCII degradation of emoji glyphs is handled by AgentStatus.asciiify (q-14 lesson).
