---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: research
---

# Research

- Named follow-up (NOT in this change's scope): `tob agents` has no ascii/locale degradation — it prints the board unconditionally and under `LC_ALL=C` emits 🟢/⬜/✅/⛔ raw. Not a regression (the old `●` U+25CF was non-ASCII too) and this delta's ascii contract is scoped to the `agent status` roster; a follow-up ticket should give `tob agents` the same `--ascii`/locale degradation as `agent status`. (Primary review of q-18-3, finding 8, 2026-12-12.)
