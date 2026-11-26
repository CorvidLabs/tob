# Requirements (change summary)

Full normative text in `deltas/core.md` (MODIFIED `REQ-core-26`,
MODIFIED `REQ-core-27`).

## REQ-core-26 — compute from evidence (depth)

- Level `floor(sqrt(max(0, xp) / base))` with `curve`/`base` from the
  profile `character_config:` front-matter block (defaults `sqrt`/100;
  1.0 accepts only `sqrt`; `base` positive integer; config drives level
  **and** xp-to-next).
- XP awards configurable (`completion` 40, `review_verdict` 15,
  `completion_min_chough` 50 defaults); worker row with chough ≥
  threshold earns completion; each `reviewer` row earns the verdict award.
- Skill bands from the **unrounded** mean; exact boundaries 65/75/90 in
  the upper band; sub-3-row cap at 2 with `capped, n=<rows>`.
- Stats: `review_accuracy`, `test_pass_rate` (computed from evidence when
  rows carry it, null otherwise), `gate_discipline`, `throughput_tok_s`
  (null without a cited record), `tasks_completed`; every stat carries
  row-level provenance citations
  (`scorecard:<file>:<row>:<ts>`, empty = unknown).
- Front matter: `character_config:` (config) and `character:` (computed
  block, design §3 shape) parse and re-emit with byte-stable idempotency;
  stored v0 JSON decodes leniently.

## REQ-core-27 — `tob agent status` (depth)

- v0 surface unchanged (roster, party, log, `--panel`, `--ascii`,
  `--json`, read-only).
- New `--profile <path>`: reads `character_config:` from the profile
  front matter and drives the computation; plain errors (missing file
  names the path; invalid config names the bad value).
- Sheet: per-stat provenance lines (one per stat with citations, stat
  order, then `tasks_completed`); stats line renders `tests <pct>%` when
  `test_pass_rate` has evidence, else `tests n/a`.
- Golden panel output (default and `--ascii`) byte-exact per design
  §11.5.

## Non-goals

Ledger citation kinds (grammar only); `gate_discipline`/`throughput`
values; file writes; persona resolution; other characters' scorecards;
new subcommands.
