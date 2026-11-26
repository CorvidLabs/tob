---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: testing
---

# Testing

All depth tests live in `Tests/TobKitTests/CharacterTests.swift`
(14 new, 3 v0 tests updated to the depth provenance contract). The v0
module already exists in base, so the new tests pin the depth behavior
and the updated v0 tests pin the intentional contract change (row-level
citations replace the path-only provenance line).

## Level curve config (T2)

- Boundaries (base 100): xp 0/99/100/399/400/899/900/10000 → level
  0/0/1/1/2/2/3/10 with next 100/100/400/400/900/900/1600/12100.
- Negative xp clamps: xp −100 → level 0 (the max(0, ·) NaN guard).
- Config: base 25 → xp 25 → level 1 / next 100; `curve: linear`,
  `base: 0`, negative awards, `completion_min_chough: 101` → plain
  `badConfig` errors naming the key and the value (no silent fallback).
- Award config drives the economy on the real extract: default → 85;
  `review_verdict: 30` → 130 (level 1, next 400);
  `completion_min_chough: 10` → 125, tasks_completed 2 (the chough-10
  row completes under the lowered threshold).

## Unrounded bands (T3)

- Exact boundaries on the unrounded mean: 49.9 → 1, 50.0 → 2, 64.9 → 2,
  65.0 → 3, 74.9 → 3, 75.0 → 4, 89.9 → 4, 90.0 → 5, nil → 0.
- Rounding trap through compute: nine 75s + one 74 (unrounded mean 74.9,
  display 74.9) computes skill level 3 — a rounded 75 would be 4;
  (64+65+64+65)/4 = 64.5 computes 2 (a rounded-to-int 65 would be 3).
- Cap alignment: the v0 spec caps every skill with <3 scored rows; v0
  code left process/testing uncapped — a single chough-90 row pools
  process to one value → band 5 capped to 2 (`capped, n=1`).
- Flints extract golden (real file): code 4 (86.6, n=5), review 2
  (59.7, n=3), process 4 (76.4 pooled over 14), writing 2 (capped, n=2),
  testing 0.

## Provenance (T5)

- `review_accuracy` cites exactly the three reviewer rows
  (`scorecard:<path>:1:2026-11-20 20:30`, `:2:2026-11-20 21:10`,
  `:7:2026-11-21 01:25`); `tasks_completed` cites exactly the chough-60
  row 8; every null stat carries `[]`.
- `test_pass_rate` from evidence: synthetic rows 70/80 → 0.75 with both
  rows cited (the testing skill reads the same field); the committed
  extract stays null with `[]`.
- v0-era stored block JSON (no `tasksCompletedProvenance`) decodes
  leniently.

## Front matter (T6)

- Round-trip: hand-written keys (including an indented `tags:` list) plus
  full `character:` + `character_config:` blocks parse (values, null
  stats, inline provenance lists, body preserved); emit is byte-stable
  idempotent (`emit(parse(emit(parse(t)))) == emit(parse(t))`) and
  canonical text re-emits byte-identical; a body-only file emits back
  unchanged.
- Malformed blocks: unknown key inside `character:`/`character_config:`,
  duplicate top-level key, `curve: linear` → plain errors naming the
  key/value.

## Golden panel + real path (T7–T8)

- `--panel flint` on the committed extract (fresh empty `TOB_QUESTS`
  scratch root pinning `party: none`) renders exactly the design §11.5
  sheet — roster, skills in fixed order with zeros and the capped
  annotation, stats line, the `review_accuracy` and `tasks_completed`
  provenance lines, party, log — byte-for-byte (default glyphs and
  `--ascii`, the latter verified inside ASCII bytes: `·` → `-`, `#`/`.`
  bars, `+`/`|` edges).
- `--profile` (real path, temp profile files): `review_verdict: 30`
  renders `FLINT Lv 1 · 130/400 xp`; a profile without `character_config:`
  keeps the v0 numbers; a missing profile path and `curve: linear` exit 1
  with plain messages naming the path / key / value; the error
  descriptions are unit-asserted.
- `--json` decodes with the strict decoder and carries
  `tasksCompleted`, `tasksCompletedProvenance` (row 8) and the three
  row-level `review_accuracy` citations.
- Handler tested the way it is really called: `AgentStatus.parseAsRoot`
  + `run()` with the env roots (the v0 pattern, kept).

## Chough cases

`.chough/cases/core.character.cases.toml` (written in the build, inside
the declared `.chough/cases` path): TC-core-character-depth-level-curve,
TC-core-character-depth-provenance and TC-core-character-depth-golden-panel,
each bound to `swift test --filter CharacterTests` with `0 failures`
expected. Running or recording them belongs to the test stage (see
tasks.md plain-text note).

## Repository checks

`swift build && swift test` green after the build: 194 tests, 0
failures. A real-path run of the built `.build/debug` binary finished
the build stage (roster with the default scorecard; `--profile` driving
the computation; missing-profile and invalid-config plain errors, exit 1).
