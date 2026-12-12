---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: design
---

# Design

# Design

Reuse BoardRenderer/BoardStatus directly; AgentStatus maps its state strings onto
BoardStatus (done/active/waiting/blocked) at the render seam, keeping its own data
model untouched. AgentsCommand's party table takes the same mapping. Color decision
stays at the command layer (colorDecision-style seam like q-18-1).
