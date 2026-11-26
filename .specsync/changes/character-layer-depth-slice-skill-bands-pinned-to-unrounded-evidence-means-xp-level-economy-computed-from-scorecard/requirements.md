---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: requirements
---

# Requirements

This change modifies REQ-core-1 (subcommand list gains `agent`) and adds
REQ-core-29 (the character engine in TobKit) and REQ-core-30 (the
`agent status` command). Full text in `deltas/core.md`.

## REQ-core-29 — Character engine (summary)

`TobKit.Character` computes a character's evidence block from scorecard
rows, pure and testable: skill levels 0–5 from the **unrounded** mean of
each skill's mapped scorecard fields (bands 1 = <50, 2 = 50–65, 3 = 65–75,
4 = 75–90, 5 = ≥90, 0 = no values; a mean of exactly 65/75/90 belongs to
bands 3/4/5) with fewer than 3 scored values capping the skill at level 2;
XP from configurable award values (non-null `review_accuracy` row = review
verdict; `chough >= completion_min_chough` row = scoped task completion);
level `floor(sqrt(max(0, xp) / base))`, `xp_next = base × (level+1)²`, with
`curve`/`base` read from the profile's `character_config:` front-matter
block (defaults `sqrt`/100; `curve` accepts only `sqrt` in 1.0); per-stat
and per-skill provenance lists (`scorecard:<file>:<row>:<ts>`,
`chough:<session-id>`, `review:<session-id>`, `decision:<gate-id>`; empty
list = unknown). Stats: `review_accuracy`/`test_pass_rate` = field mean /100
(two decimals, null without rows); `gate_discipline`/`throughput_tok_s`
null without a cited decision/ledger record; `tasks_completed` =
completion-qualifying rows. The `character:` block plus `character_config:`
round-trips through profile front matter byte-identically.

## REQ-core-30 — `agent status` command (summary)

One panel line per character under `$TOB_CHARACTERS_DIR` (default: the
user-owned character-state directory under the home, named in design doc
§11.5), computed from `<dir>/<name>/profile.md`
and `<dir>/<name>/scores.jsonl`; `--panel <name>` the full sheet,
`--ascii` strict-ASCII glyphs, `--json` the computed blocks; read-only,
offline, loud failures (unknown `--panel` name exits non-zero; missing
root prints `(no characters)` and exits 0).
