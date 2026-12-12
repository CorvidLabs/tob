# Changelog — `tob quest list` renders as a quest board: tree characters and status glyphs

- **Added**: `Sources/TobKit/BoardRenderer.swift`, the shared board renderer
  (REQ-core-board-1/2/3, TOB-18). It is a pure function over structured rows —
  no file, environment or terminal I/O, and the same rows always render to the
  same bytes — so one vocabulary can serve `tob quest list`, `tob agent status`
  and the dashboard's quests card. Rows carry a label, a status, an optional
  note and children; the renderer prints `├──` for every row but the last child
  of its parent, `└──` for the last, and `│   ` to continue under a non-last
  row, with one status glyph per status: done ✅, active 🟢, waiting ⬜,
  blocked ⛔.
- **Changed**: `tob quest list` now prints the board instead of one flat line
  per quest. Every row keeps its **status word** next to the glyph —
  `⬜ q-1  quest  waiting  Fix the login bug`, `├── ⬜ q-1-1  open  worker:
  qwen4  Verify the fix` — because the glyph decorates the status, it does not
  replace it: a terminal without the emoji, or a reader who greps for
  `blocked`, loses decoration and nothing else. The blocked reason stays on the
  line beneath the row it belongs to, subquests included. The empty-root line
  (`no quests yet. …`) is unchanged.
- **Changed**: ANSI color is decoration only, and only on a terminal.
  `QuestList.colorDecision(isTerminal:environment:)` is the whole decision minus
  the terminal probe and the environment read, so it is pinned without a
  terminal: color needs a terminal, and `NO_COLOR` present and non-empty turns
  it off (no-color.org) — an unset or empty `NO_COLOR` is not a request. The
  renderer's own `color:` flag is what emits the escapes, so the no-color render
  carries the full meaning in glyphs, tree characters and words.
