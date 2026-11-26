# 2026-11-25 — `tob agent status`: character panels (v0)

New `tob agent status` command (quest q-18): renders per-model character panels
computed read-only from existing evidence — the scorecard extract
(`docs/evidence/flint-scores.jsonl`) and the quest store. Roster line, `--panel
<name>` full sheet (skills bands, stats with provenance, party, log), `--json`,
`--ascii` fallback. XP is display-only; nothing writes the character-state store.
