## Added

### REQUIREMENT REQ-dashboard-6

**The dashboard SHALL render a "Quests" card from the same quest ledger `tob
quest list` reads, through the shared board renderer's vocabulary (core module's
REQ-core-board-1/4): one row per quest and subquest carrying the shared
BoardStatus glyph AND the quest's text label — done ✅, active 🟢, waiting ⬜,
blocked ⛔ — with the tree structure preserved and every dynamic string
HTML-escaped through the page's `esc` seam.** The card SHALL be absent when the
ledger holds no quests or cannot be read, never an empty shell and never a
crash; all other cards and the page's structure SHALL be unchanged. This
requirement extends the page's collected sources (REQ-dash-2) and the card list
(REQ-dash-4); it changes no clause of either.

#### Acceptance Criteria

- AC1: the quests card renders each quest and subquest with the shared
  BoardStatus glyph AND text label, matching what `tob quest list` shows for
  the same ledger; never glyph alone, never color-only.
- AC2: the card is absent (not an empty shell) when the ledger holds no quests.
- AC3: all dynamic text is HTML-escaped through the page's `esc` seam; tree
  characters render correctly in the page (or their HTML-safe equivalent,
  pinned).
- AC4: the collect pass reads the same quest root `tob quest list` reads; a
  missing or unreadable ledger renders the absent card, never a crash.
- AC5: the rest of the dashboard page is unchanged (same panels, same data);
  the full test suite passes.

#### Source

Criterion TOB-18 (hi/tob.md): the orchestrator's hand-rendered quest board is
the bar for tob's own UI. This is q-18-4, the last piece of that criterion —
the dashboard quests card also delivers q-16-1 (dashboard mission control's
quests card). Delivered after q-18-1 (PR #148) and q-18-3 (PR #150).
