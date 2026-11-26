---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: docs
---

# Docs

- `docs/DESIGN-character-layer.md` §11 (depth-slice schema) — written
  design-first, before any code: the `character_config:`/`character:`
  front-matter schema, the level-curve config and boundary table, the
  scorecard adapter contract (field mapping, award rules, the
  `completion_min_chough` threshold and its ledger relationship), the
  provenance citation grammar, and the golden panel layout with the
  `--ascii` glyph map. Existing approved sections are untouched; §9's
  open questions stay open (the `curve` field reserves the choice).
- `changelog.d/2026-11-26-<change-id>.md` — user-facing note: the
  `agent status` command (panels, `--panel`, `--ascii`, `--json`), the
  evidence rules behind the numbers (unrounded means, the completion
  threshold), and the config knobs in profile front matter.
- README command table: intentionally out of the declared paths — the
  `agent` row is a follow-up docs change (the command family is new
  surface; `tob --help` already lists it).
