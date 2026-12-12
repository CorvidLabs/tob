---
id: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
state: implementing
type: feature
base_commit: f7efb459d7772343d3f715f9c16e600713844063
---

# The board renderer renders tob's own command output as a quest board: tree characters, status glyphs, glanceable

## Intent

the board renderer renders tob's own command output as a quest board: tree characters, status glyphs, glanceable

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob quest list, tob agent status and tob agents view render through one shared board renderer: tree characters (├──/└──), status glyphs (done ✅ / active 🟢 / waiting ⬜ / blocked ⛔), ANSI color only when the terminal supports it and never color-only; every existing output test still passes and the renderer has red-first pins for glyph choice, tree shape, and the no-color path

## No-spec Rationale

Not applicable
