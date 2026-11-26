# Delta — core

Quest q-10 depth slice (tob 1.0 character layer). This checkout contains no
character code (the v0 panel never landed here — see the change's
context.md), so the delta adds the character engine (REQ-core-29) and the
`agent status` command (REQ-core-30), and grows the subcommand list of
REQ-core-1 with `agent`. Formulas and rules are the human-approved ones from
`docs/DESIGN-character-layer.md` (§3/§4/§6); §11 (written design-first by
this change) is the implementation schema: profile front-matter
`character_config:`/`character:` blocks, the scorecard adapter contract,
the provenance citation grammar and the golden panel layout.

## MODIFIED

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.3.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `agent`, `image`, `voice`,
`hc`, `omlx`, `dashboard`. Satisfies TOB-1 (readable help) and TOB-7 (Swift
first).

Acceptance Criteria:
- `tob --version` prints `0.3.1` (set in `CommandConfiguration`, `Sources/tob/Tob.swift`).
- `tob --help` prints the abstract and one line per subcommand, each with its own `--help`.
- The top-level discussion states that `tob hc` forwards to Herdr Core and that
  `chough`, `specsync`, and `hi` are not forwarded.

## ADDED

### REQUIREMENT REQ-core-29

`TobKit.Character` SHALL compute a character's evidence block from
scorecard rows, in pure testable form (no network I/O, no writes):

- **Skills (0–5)** from the unrounded mean of each skill's mapped scorecard
  fields — `code` ← `code`, `review` ← `review_accuracy`,
  `writing` ← `writing_accuracy`, `testing` ← `test_pass_rate`,
  `process` ← the pooled non-null values of `chough`, `specsync`,
  `gates_safety`. Bands: 0 = no values, 1 = <50, 2 = 50–65, 3 = 65–75,
  4 = 75–90, 5 = ≥90; a mean of exactly 65, 75 or 90 belongs to bands 3, 4
  or 5, and the band is computed from the unrounded mean (never a rounded
  one). A skill with fewer than 3 scored values is capped at level 2
  regardless of the mean.
- **XP** from configurable award values (profile `character_config:`,
  defaults): a row whose `scores.review_accuracy` is non-null is a review
  verdict (`review_verdict`, default 15); a row whose `scores.chough` is
  present and `>= completion_min_chough` (default 50) is a scoped task
  completion (`completion`, default 40).
- **Level** `floor(sqrt(max(0, xp) / base))` (0-indexed) and
  `xp_next = base × (level + 1)²`, with `curve` and `base` read from the
  profile's `character_config:` front-matter block (defaults `sqrt`, 100);
  in 1.0 `curve` accepts only `sqrt` — any other value is a plain
  validation error (the other curves stay the design's open question), and
  `base` is a positive integer.
- **Provenance**: every skill and stat carries a list of citations —
  `scorecard:<file>:<row>:<ts>` (1-based row), `chough:<session-id>`,
  `review:<session-id>`, `decision:<gate-id>` — and an empty list means
  unknown. A skill's list names the rows that contributed to its mean; a
  stat's names the rows behind its number.
- **Stats**: `review_accuracy` and `test_pass_rate` are the mean of the
  corresponding field / 100 (two decimals, null without rows);
  `gate_discipline` and `throughput_tok_s` are null without a cited
  decision/ledger record (missing evidence is null, never a fabricated
  number); `tasks_completed` counts completion-qualifying rows.
- The profile front-matter `character:` block (the design's §3 computed
  shape) plus `character_config:` SHALL parse from, and re-emit into,
  profile front matter byte-identically (round-trip).

Satisfies TOB-7, TOB-8 and TOB-9.

Acceptance Criteria:
- The committed extract `docs/evidence/flint-scores.jsonl` computes the
  design appendix's block exactly: skills code 4, process 4, review 2,
  writing 2 (capped, n=2), testing 0; xp 85 (1 × 40 + 3 × 15); level 0;
  xp_next 100; `review_accuracy` 0.60; `test_pass_rate` null;
  `gate_discipline` null; `throughput_tok_s` null; `tasks_completed` 1.
- Band boundaries use the unrounded mean: 64.9 → 2, 65.0 → 3, 74.9 → 3,
  75.0 → 4, 89.9 → 4, 90.0 → 5; the rounding trap is pinned (e.g. a mean
  of 74.9 must not band 4 because the rounded value 75 would).
- Fewer than 3 scored values caps the skill at 2 regardless of the mean;
  zero values is level 0.
- Level-curve boundaries (base 100): xp 0 → 0, 99 → 0, 100 → 1, 399 → 1,
  400 → 2, 899 → 2, 900 → 3, 10000 → 10, with xp_next 100, 100, 400, 400,
  900, 1600, 1600, 12100; a negative xp (−100) clamps to level 0 (no NaN);
  a configured base (e.g. 25) changes the curve (xp 25 → level 1,
  xp_next 100), and a non-`sqrt` curve value is a plain validation error.
- Provenance: every stat and skill carries its citation list (the flint
  extract's `review_accuracy` cites exactly the three reviewer rows); a
  null stat carries an empty list; parsing a profile carrying a full
  `character:` block and re-emitting the front matter is byte-identical.
- Old input: a store without a `test_pass_rate` field (the committed
  extract) parses and computes unchanged — testing 0, `test_pass_rate`
  null — so stores written before this change keep reading.

### REQUIREMENT REQ-core-30

`tob agent status` SHALL print one character panel line per character found
under `$TOB_CHARACTERS_DIR` (default `~/.local/share/tob/characters`),
each computed from `<dir>/<name>/profile.md` (front matter:
`character_config:` for the curve and award config; `author_model` and
`family` for the header) and `<dir>/<name>/scores.jsonl`. `--panel <name>`
SHALL render the full sheet (header `<NAME> Lv <level> · <xp>/<xp_next> xp`
with the left field padded to 44 characters, then `<author_model> ·
<family>`; the skills line; the stats line; the log line), `--ascii` SHALL
render the same sheet with strict-ASCII glyphs (`├─` → `+--`, `└─` → `\--`,
`█` → `#`, `░` → `.`), and `--json` SHALL print the computed blocks. Skills
sort level-descending (canonical order `code, review, process, writing,
testing` breaks ties), zero-level skills are omitted, and capped skills
carry the annotation `(capped, n=<count>)`. A missing or empty characters
directory prints `(no characters)` and exits 0; `--panel <name>` for an
unknown character SHALL exit non-zero with a plain message. The command is
read-only: it writes no files and makes no network calls. Satisfies TOB-1,
TOB-2, TOB-5, TOB-6, TOB-8 and TOB-9.

Acceptance Criteria:
- Against a temp `TOB_CHARACTERS_DIR` holding the committed flint extract
  and a profile with `character_config`, `--panel flint` prints the golden
  sheet: header `FLINT Lv 0 · 85/100 xp` plus `flint-oQ4e · Recursive`;
  skills `code ████░ 4 · process ████░ 4 · review ██░░░ 2 · writing ██░░░ 2
  (capped, n=2)`; stats `review-accuracy 60% · tests n/a · gate-discipline
  n/a (no recorded violations)`; log `9 scored rows · 1 completion · 0 tool
  errors`; and `--ascii` prints the glyph-mapped variant of the same
  sheet.
- A row with `chough` below the threshold (the extract's LEFT-UNCOMMITTED
  row, chough 10) earns no completion XP; a writer row (`chough` null)
  earns nothing; the three reviewer rows earn 3 × 15.
- `--panel <name>` for an unknown name exits non-zero with a plain
  message; a missing root exits 0 printing `(no characters)`.
- `--json` output decodes with a strict JSON decoder and matches the
  computed block (level, xp, xp_next, skills, stats, provenance).
- The command handler is tested the way it is really called
  (`parseAsRoot` + `run()` with the environment-root override), not only
  the pure helpers.
