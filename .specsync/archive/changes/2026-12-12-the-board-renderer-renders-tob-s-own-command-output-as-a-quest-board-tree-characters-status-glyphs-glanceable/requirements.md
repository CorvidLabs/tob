---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: requirements
---

# Requirements

# Requirements

- REQ-core-board-1: tob's quest list renders through the shared board renderer: tree
  characters for nested rows (non-last `├──`, last `└──`, `│   ` continuation), one status
  glyph per quest status (done ✅, active 🟢, waiting ⬜, blocked ⛔), and the text label
  always present so meaning never depends on color.
- REQ-core-board-2: ANSI color is emitted only when the caller requests it; the no-color
  render is byte-identical in structure (same glyphs, same tree) without escape sequences.
- REQ-core-board-3: the renderer is a pure function over structured rows — same input,
  same output bytes; it performs no file, environment, or terminal I/O.
