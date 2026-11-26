---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: docs
---

# Docs

- `docs/DESIGN-character-layer.md` §11 (depth-slice schema) — written
  design-first, corrected during the refresh to the landed v0 reality
  (role-based award rules in §11.3, stat-level provenance in §11.4,
  the exact golden sheet with per-stat provenance lines and the `--ascii`
  glyph map — including `·` → `-` — in §11.5, `--profile` as the config
  surface). Existing approved sections are untouched; §9's open questions
  stay open (the `curve` field reserves the choice).
- `changelog.d/2026-11-26-character-panel-depth-config-provenance.md` —
  user-facing note: `--profile` and the `character_config:` schema,
  row-level provenance on every stat, `test_pass_rate` from evidence,
  the front-matter round-trip, the JSON additions, with the test and
  real-path evidence summary.
- README command table: the `tob agent status` row now documents
  `--scorecard`/`--profile` and the config they drive.
