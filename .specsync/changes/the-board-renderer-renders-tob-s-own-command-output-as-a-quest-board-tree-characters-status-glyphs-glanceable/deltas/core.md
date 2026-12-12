# Delta — core

## Modified

### REQUIREMENT REQ-core-board-1

tob's quest list SHALL render through the shared board renderer with tree characters for
nested rows (non-last child `├──`, last child `└──`, continuation `│   `) and one status
glyph per quest status (done ✅, active 🟢, waiting ⬜, blocked ⛔); the text label SHALL
always accompany the glyph so meaning never depends on color.


#### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

#### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### REQUIREMENT REQ-core-board-2

The renderer SHALL emit ANSI color only when the caller requests it; the no-color render
SHALL keep the same glyphs and tree structure with no escape sequences.


#### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

#### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### REQUIREMENT REQ-core-board-3

The board renderer SHALL be a pure function over structured rows: identical input SHALL
produce identical output bytes, and it SHALL perform no file, environment, or terminal
I/O.

#### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

#### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

