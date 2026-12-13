---
id: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
state: verifying
type: feature
base_commit: 1a6c073d269811121908283d0f7f1578e97158a7
---

# The dashboard's quests card renders the quest ledger through the board renderer's vocabulary: the same status glyphs and labels as quest list, HTML-escaped, tree structure preserved, card absent when no quests exist

## Intent

The dashboard's quests card renders the quest ledger through the board renderer's vocabulary: the same status glyphs and labels as quest list, HTML-escaped, tree structure preserved, card absent when no quests exist

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- AC1: the dashboard's quests card renders each quest and subquest with the shared BoardStatus glyph AND text label (done ✅, active 🟢, waiting ⬜, blocked ⛔) matching what tob quest list shows for the same ledger — never glyph alone, never color-only. AC2: the card is absent (not an empty shell) when the ledger holds no quests. AC3: all dynamic text is HTML-escaped through the dashboard's esc() seam; the board vocabulary's tree characters render correctly in the page (or their HTML-safe equivalent, pinned). AC4: the collect pass reads the same quest root tob quest list reads; a missing/unreadable ledger renders the absent card, never a crash. AC5: the rest of the dashboard page is unchanged (same panels, same data); full test suite passes.

## No-spec Rationale

Not applicable
