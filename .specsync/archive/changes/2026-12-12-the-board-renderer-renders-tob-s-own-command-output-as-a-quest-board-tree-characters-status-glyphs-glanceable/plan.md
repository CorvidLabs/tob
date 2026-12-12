---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: plan
---

# Plan

## Approach

One shared board renderer in TobKit (`Sources/TobKit/BoardRenderer.swift`): pure functions
that take structured rows (label, status, children/depth) and return the rendered string.

- Status glyph map: done ✅, active 🟢, waiting ⬜, blocked ⛔ — one glyph per status, tested.
- Tree shape: `├──` for non-last children, `└──` for the last, `│   ` continuation — the
  orchestrator's hand-drawn board shape (TOB-18 Source).
- Color: ANSI color applied only when the caller passes `color: true` (the command decides
  via terminal detection it already does); the no-color path is glyph-and-character only,
  so meaning never depends on color.
- Pure and deterministic: same input rows, same output bytes — the commands feed it their
  existing models (quest list rows, agent status roster), so the renderer owns zero I/O.

Wire-up (q-18-1 scope): `tob quest list` renders through the renderer. `tob agent status`
and `tob agents view` follow in q-18-3 to keep this change reviewable.

## Out of scope

- Dashboard HTML (q-18-4 renders the same vocabulary in HTML separately).
- The `tob hc` removal (q-14) and any quest-ledger schema change.
- Reworking `tob agent status` output shape (it already matches; q-18-3 only swaps the
  rendering path).

## Steps

1. Red-first pins in `Tests/TobKitTests/BoardRendererTests.swift`: glyph per status, tree
   characters for nested rows, last-child corner, no-color determinism, color flag adds
   ANSI only when set.
2. Implement `BoardRenderer` (pure, no I/O, no localization).
3. Wire `tob quest list` through it; keep the existing quest-list tests passing (the
   output shape change is the public contract, pinned by updated tests).
4. Full suite + lint green; `tob quest list` live render verified.

## Risks

- Emoji glyph width varies by terminal — the renderer always emits the glyph plus the
  text label, so a narrow terminal loses decoration, not meaning.
- Existing quest-list output tests may pin the old format — they get updated in the same
  change and the diff says so (public contract: yes).

## Constraints consulted

- TOB-18 (Leif, line 1156): the orchestrator's hand-drawn board is the bar.
- House rule: lint ceiling 800 lines/file; the renderer is a new file, so existing files
  do not grow.
- Lesson 2026-12-12 (chough evidence/cases): keep records free of absolute local paths.