---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: tasks
---

# Tasks

# Tasks

1. Red-first `BoardRendererTests` pins (glyph map, tree, no-color, color, determinism).
2. `Sources/TobKit/BoardRenderer.swift` — pure renderer, status enum → glyph map.
3. Wire `tob quest list` through the renderer; update the quest-list output pins.
4. Requirement evidence rows + cases bound; suite + lint green; live render verified.
