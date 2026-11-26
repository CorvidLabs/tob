---
id: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
state: draft
type: feature
base_commit: 8df3e203d9c509a7e2354a6df0461ce0701816d5
---

# Character layer depth slice: skill bands pinned to unrounded evidence means, XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next), per-stat provenance in the profile front-matter schema, with level-curve boundary, provenance round-trip and golden panel tests

## Intent

Character layer depth slice: skill bands pinned to unrounded evidence means, XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next), per-stat provenance in the profile front-matter schema, with level-curve boundary, provenance round-trip and golden panel tests

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- the agent status panel renders each character computed from scorecard rows: level, xp and xp-to-next, 0-5 skill bands and stats, every stat row carrying its provenance list; --panel <name> renders the full sheet, --ascii renders strict-ASCII glyphs, and an unknown character exits non-zero with a plain message. Skill bands are pinned to UNROUNDED evidence means: the committed flint scorecard extract yields code 4 (86.6), review 2 (59.7), process 4 (pooled 76.4 over 14 values), writing 2 (mean 90, n=2, capped at 2). XP from the same extract is 85 (one chough-tied completion x 40 plus three review verdicts x 15), level 0, xp_next 100, matching the design appendix; level-curve boundary tests cover xp 0, 99, 100, 399, 400, 899, 900, 10000 and the negative-xp clamp. A profile front-matter character block with per-stat provenance round-trips byte-identically (parse, re-emit), and the old input still parses and computes unchanged (docs/evidence/flint-scores.jsonl).

## No-spec Rationale

Not applicable
