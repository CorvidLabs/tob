---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: requirements
---

# Requirements

The canonical requirement text this change lands is in `deltas/core.md` (full new
text of REQ-core-26, REQ-core-38, REQ-core-41) and is applied verbatim to
`specs/core/requirements.md`. Summary of the contract deltas:

- REQ-core-26: the level curve accepts `sqrt` and `classic`; the default becomes `classic` (classic-curve thresholds pinned, cap 99, level 1 begins at 0 xp); total XP adds the runtime source XP; a level never changes command behavior.
- REQ-core-38: operator-tweakable weights in `~/.config/tob/xp.toml` (requests, tokens-per-second, confidence, tob-use, `[names]` map); requests pay only a seat the session or ledger names (a shared model total pays nobody); tokens-per-second pays only the seat's own session rate; a ledger event MAY record the change's confidence and witnessed change awards scale by the confidence multiplier (no recorded confidence → full award, history never repriced); the panel shows the four source bars with provenance; XP display-only.
- REQ-core-41: the usage award and daily cap come from `xp.toml` (binary defaults 2 and 40); everything else about the usage gate is unchanged.
