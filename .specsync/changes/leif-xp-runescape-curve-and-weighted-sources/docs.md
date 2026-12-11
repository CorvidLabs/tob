---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: docs
---

# Docs

- README gains an "Agent XP" note: the level curve defaults to the classic big curve (cap 99, `curve: sqrt` still valid); the four XP sources and their weights live in `~/.config/tob/xp.toml` (shipped defaults when the file is absent); the `[names]` map aliases old scorecard/ledger names to current seats; XP stays display-only.
- The panel's own wording carries the provenance for every number (oMLX usage today, own-session tok/s, ledger rows), so no separate man page is needed.
