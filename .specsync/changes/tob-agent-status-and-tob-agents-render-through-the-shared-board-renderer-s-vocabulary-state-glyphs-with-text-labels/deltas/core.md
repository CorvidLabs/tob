## Added

### REQUIREMENT REQ-core-board-4

tob's agent surfaces SHALL render through the shared board renderer's vocabulary:
`tob agent status` SHALL render the party table with the same status
vocabulary and glyph+label pairs, `tob agents` SHALL mark each agent's state with
the shared BoardStatus glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔) AND always
accompany the glyph with the text label, and no surface SHALL be color-only — with
color disabled the output keeps the full meaning. Rendering SHALL be pure and
byte-stable: the same structured input always renders to the same bytes, the
renderer performs no file, environment, or terminal I/O, and ANSI color is emitted
only when the caller requests it.

#### Acceptance Criteria

- AC1: `tob agent status` renders the party table with the shared BoardStatus
  glyph AND its text label; done/active/waiting/blocked map to the shared
  vocabulary.
- AC2: `tob agents` renders each agent's state with the same status vocabulary and
  glyph+label pairs.
- AC3: with color disabled the output contains no ANSI escape bytes; with color
  enabled the same render plus color codes — glyphs, labels and alignment
  identical.
- AC4: rendering the same input twice yields byte-identical output; the renderer
  stays pure (no file/env/terminal I/O).
- AC5: behavior beyond the status vocabulary is unchanged: same JSON keys and
  fields, same exit codes, same error messages; the full test suite passes.

#### Source

Criterion TOB-18 (hi/tob.md): the orchestrator's hand-rendered quest board is the
bar for tob's own UI. Criterion scope names three commands — quest list (delivered
by q-18-1, PR #148, REQ-core-board-1/2/3), and agent status + agents view
(delivered by this change, q-18-3). The deferral of agent status + agents to
q-18-3 was stated in the criterion scope gate of the q-18-1 change (the
board-renderer quest-list slice), which Leif approved on 2026-12-12; that gate
scoped q-18-1 and is not an approval of this delta — this delta's definition
approval is a separate gate only Leif can record.
