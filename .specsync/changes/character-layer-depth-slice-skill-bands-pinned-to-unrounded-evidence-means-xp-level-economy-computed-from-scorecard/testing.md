---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: testing
---

# Testing

All new tests live in `Tests/TobKitTests/CharacterTests.swift` (plus the
command-handler cases). The module does not exist at base, so every new
test fails without the change by absence; the old-input and golden tests
additionally pin behaviour against the committed evidence.

## Level curve (T2)

- Boundaries (base 100): xp 0 → level 0 / next 100; 99 → 0 / 100; 100 → 1
  / 400; 399 → 1 / 400; 400 → 2 / 900; 899 → 2 / 900; 900 → 3 / 1600;
  10000 → 10 / 12100.
- Negative xp clamps: xp −100 → level 0 / next 100 (the NaN guard, §4).
- Config: base 25 → xp 25 → level 1 / next 100; `curve: linear` (any
  non-`sqrt` value) → plain validation error; `base: 0` → error.

## Skill bands (T3)

- Exact boundaries on the unrounded mean: 49.9 → 1, 50.0 → 2, 64.9 → 2,
  65.0 → 3, 74.9 → 3, 75.0 → 4, 89.9 → 4, 90.0 → 5.
- Rounding trap pinned: values 74 and 75 (mean 74.9) must band 3, not 4
  (a rounded 75 would mis-band); values 64 and 65 (mean 64.5) must band 2.
- Cap: a single 95 → level 2 (capped, n=1); two 90s → 2 (capped, n=2);
  zero values → 0.
- Process pooling: the flint extract pools 14 values (2 chough + 3
  specsync + 9 gates) → mean 76.4 → band 4; the three field means (35.0 /
  36.7 / 98.9) are not the skill (the appendix rule).

## XP / stats / provenance (T4–T5), flint extract golden

- xp = 85 exactly: one completion (the chough-60 row) × 40 + three review
  verdicts (65, 44, 70) × 15. The chough-10 row (LEFT UNCOMMITTED) earns
  nothing; the writer row (chough null) earns nothing; the three
  chough-less worker rows earn nothing pending records.
- level 0, xp_next 100; `tasks_completed` 1; `review_accuracy` 0.60
  (mean 59.66… / 100, two decimals) citing exactly the three reviewer
  rows; `test_pass_rate` null with `[]`; `gate_discipline` null with `[]`;
  `throughput_tok_s` null with `[]`.
- Award config: `review_verdict: 30` on the same rows → 40 + 3×30 = 130
  (the table is config, not code).

## Front matter (T6)

- Round-trip: a profile front matter carrying both a hand-written block
  set (title/date/agent_review/human_review, including the
  unstructured `human_review: approved (Leif, …)` value) and a full
  `character:` + `character_config:` block parses, re-emits
  byte-identically, and preserves every unknown top-level key.
- A typo'd key inside `character_config:` → plain error (no silent
  default).

## Golden panel + real path (T7–T8, TOB-9)

- `--panel flint` against a temp `TOB_CHARACTERS_DIR` (extract + profile
  with `character_config`) prints exactly the golden sheet of design doc
  §11.5 (header padding 44, sort order, `(capped, n=2)`, stats line, log
  line `9 scored rows · 1 completion · 0 tool errors`); `--ascii` prints
  the glyph-mapped sheet (`+--`, `\--`, `#####`-style bars with `.`).
- `--json` decodes with a strict decoder and matches the block (85/0/100,
  skills, stats, provenance lists).
- `tob agent status` (roster) lists the character; unknown `--panel`
  name → non-zero exit + plain message; missing root → `(no characters)`
  + exit 0.
- Command handler tested the way it is really called:
  `AgentStatus.parseAsRoot([...])` + `run()` with `setenv("TOB_CHARACTERS_DIR", …)`,
  the `tob quest` test pattern (TobCommandTests).

## Chough cases

`.chough/cases/core.character.cases.toml` (written during the build, in
this change's declared `.chough/cases` path): TC-character-level-boundary
and TC-character-panel-golden bound to the unit tests above. Running or
recording them belongs to the test stage (see tasks.md plain-text note).

## Repository checks

`swift build && swift test` after every code edit (the fledge config has
no fmt/lint tasks; the suite is the check). A real-path run of the built
binary against a scratch `TOB_CHARACTERS_DIR` finishes the test stage.
