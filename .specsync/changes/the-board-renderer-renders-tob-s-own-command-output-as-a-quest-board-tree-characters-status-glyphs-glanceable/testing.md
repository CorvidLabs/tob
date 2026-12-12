---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: testing
---

# Testing

# Testing

- Red-first pins in `Tests/TobKitTests/BoardRendererTests.swift` (REQ-core-board-1/2/3):
  glyph chosen per status; tree characters for nested + last-child rows; no-color output
  has no ANSI escapes; color flag adds escapes; determinism (two calls, identical bytes).
- Quest-list command pins: `tob quest list` output carries the tree + glyphs; existing
  quest-list tests updated to the new shape in this change (public contract: yes).
- Cases: `chough cases select --path Sources/TobKit/BoardRenderer.swift` binds the new
  case file; runs recorded via `chough cases run --environment local`.
- Repo checks: `swift test` green (no regressions), `tools/lint_limits.py` clean.
