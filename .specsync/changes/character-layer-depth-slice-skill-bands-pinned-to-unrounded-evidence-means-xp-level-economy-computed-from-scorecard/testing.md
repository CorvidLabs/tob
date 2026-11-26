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

## Review fix round (iteration 2, 2026-11-26)

GLM second-family review blocked with two mediums (report /tmp/reviews/
chardepth-glm53.md; both verified by Leif). Fixed and pinned:

- M1 (escape asymmetry): `unquote` now unescapes the body of quoted
  scalars (reusing `unescapeQuoted`), so parse and emit are symmetric and
  the byte-stable idempotency criterion holds for every parseable text.
  Pinned by `testQuotedScalarEscapesRoundTripByteStable`: a `character:
  computed` value containing a double-quote AND a backslash is stable
  across three parse→emit cycles (the glm53 growth probe), and a dangling
  escape inside a quoted strict scalar is a plain error naming the field.
- M2 (redaction corruption): restored the literal project name in the
  case files the earlier doctor pass had over-redacted (core.agent-panel
  paths + steps; core.character golden-panel paths) — `tob` is the
  project's own name in its own repo, not a host leak (2026-11-22 bug
  note updated with the manifestation and the decision). All four
  automated cases re-run `passed` on the restored files; the manual
  render case re-recorded `passed` (observation 2026-11-26-…-3ed2e3).
- Cheap lows taken (glm53 #3, #4, #6): `CharacterMath.level`/`xpNext`
  are total on out-of-contract input (base ≤ 0 → 0; threshold above
  Int.max clamps to Int.max — no more `Int(…)` traps, pinned by
  `testLevelMathIsTotalOnOutOfContractInputs`); `CharacterConfig`
  decoding routes through the validating init (custom `init(from:)`;
  `{"base": 0}`, `{"curve": "linear"}` etc. decode as `badConfig` —
  pinned by `testCharacterConfigDecodingRoutesThroughValidation`);
  `parseBlock` sub-sections are strict (the five canonical design §3
  names only, duplicates refused — pinned by
  `testParseBlockRejectsDuplicateAndUnknownSubKeys`); colon-bearing
  citations pinned round-trip-stable through the front matter
  (`testCitationTimestampsWithColonsRoundTrip`).
- Ticked, not taken (noted for follow-up): glm53 #5 — when a JSONL has
  blank lines, cited row numbers are 1-based row indices, not file line
  numbers (the committed extract has no blank lines, all pins hold;
  fixing it needs loader line-tracking + a spec-text change, i.e. a new
  scope); glm53's theoretical >2^53 double-boundary inexactness (no
  action per the review itself).

`swift build && swift test`: **199 tests, 0 failures** (194 + 5 new
fix-round tests). Chough cases: 5 passed, 0 failed on the iteration-2
build.

## Chough cases

`.chough/cases/core.character.cases.toml` (written in the build, inside
the declared `.chough/cases` path): TC-core-character-depth-level-curve,
TC-core-character-depth-provenance and TC-core-character-depth-golden-panel,
each bound to `swift test --filter CharacterTests` with `0 failures`
expected. Running or recording them belongs to the test stage (see
tasks.md plain-text note).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-26 | `swift test` 194/0 on c3d0cb2 (the depth build). Unrounded bands: `testBandBoundariesOnUnroundedMeans` pins 49.9/50.0/64.9/65.0/74.9/75.0/89.9/90.0 → 1/2/2/3/3/4/4/5 (exactly 65/75/90 in the upper band); `testRoundingTrapBandsOnTheUnroundedMeanThroughCompute` pins the trap through compute (nine 75s + one 74 = unrounded 74.9 → level 3, not a rounded 75's 4; 64.5 → 2); `testCapAppliesToProcessAndTestingSkills` pins the universal <3-row cap (one chough-90 row → process band 5 capped 2, `capped, n=1`); `testNoEvidenceCharacterRendersUnknownStatsAndZeroXp` keeps 0 rows → level 0 / unknown. Curve config: `testLevelCurveBoundariesDefaultBase` pins xp 0/99/100/399/400/899/900/10000 → 0/0/1/1/2/2/3/10 with next 100/100/400/400/900/900/1600/12100 and the −100 clamp; `testLevelCurveConfiguredBase` pins base 25 (xp 25 → level 1, next 100); `testCharacterConfigValidationIsPlainAndNamesTheValue` pins `curve: linear`, `base: 0`, −5/−1 awards, `completion_min_chough: 101` → `badConfig` naming key and value. Awards: `testAwardConfigDrivesTheEconomyOnFlintRows` on the real extract (default 85; `review_verdict: 30` → 130, level 1, next 400; `completion_min_chough: 10` → 125, tasks_completed 2); `testCharacterStateComputesXpFromCompletionAndReviewerAwards` and `testWorkerRowWithoutChoughOrBelowFiftyEarnsNothing` keep the v0 award rules (chough-10 earns nothing; writer rows earn nothing). Provenance: `testProvenanceCitesTheExactRowsOnFlintExtract` (review_accuracy cites rows 1/2/7 with ts; tasks_completed cites row 8; null stats carry `[]`); `testTestPassRateComputedFromEvidenceRows` (synthetic 70/80 → 0.75, both rows cited, testing skill capped 2 n=2); `testV0EraStoredBlockDecodesWithoutTasksCompletedProvenance` (lenient old input). Front matter: `testFrontMatterRoundTripIsByteStable` (hand-written keys + full blocks parse; `emit∘emit∘parse == emit∘parse`; canonical re-emits byte-identical), `testFrontMatterRefusesMalformedBlocks` (unknown key, duplicate key, `curve: linear` → plain errors naming the key/value), `testFrontMatterAbsentParsesAsEmptyAndEmitsTheBody`. Chough case TC-core-character-depth-level-curve and TC-core-character-depth-provenance both `passed` (observation 2026-11-26-…, exit 0, `0 failures`). |
| REQ-core-27 | `swift test` 194/0 on c3d0cb2. Golden sheet: `testGoldenPanelFlintDefaultGlyphs` asserts `--panel flint` on the committed extract (fresh empty `TOB_QUESTS` scratch root → `party: none`) renders exactly the design §11.5 sheet byte-for-byte — `FLINT Lv 0 · 85/100 xp`, skills in fixed order incl. `testing ░░░░░ 0` and `(capped, n=2)`, stats line, `review_accuracy` provenance line (rows 1/2/7), `tasks_completed` line (row 8), party, log; `testGoldenPanelFlintAscii` pins the `--ascii` sheet and that every byte is < 0x80 (`·` → `-`, `#`/`.` bars, `+`/`|` edges). `--profile` real path: `testAgentStatusProfileOptionDrivesTheComputation` (temp profile `review_verdict: 30` → `FLINT Lv 1 · 130/400 xp`; profile without `character_config:` keeps 85/100; missing path and `curve: linear` exit 1) and `testProfileErrorMessagesNameTheProblem` (plain errors name the path / key / value). `--json`: `testAgentStatusJSONCarriesTasksCompletedAndRowCitations` (tasksCompleted 1, citation row 8, three row-level review citations, `[]` for the unknown). v0 behavior kept: roster real-path test (updated to row citations), `testAgentStatusUnknownPanelAndMissingScorecardExitNonZero`, `testAgentStatusIsReadOnlyOverTheCharacterStore`, `testAgentStatusPanelShowsStaleMarker*`, `testAgentStatusPartyFromQuestStoreWithTwoWorkers`, `testAgentStatusNonUTF8LocaleFallsBackToAscii`. Chough case TC-core-character-depth-golden-panel `passed` (exit 0); TC-core-agent-panel-render recorded agent-assisted `passed` (real binary: roster + full sheet + unknown-panel exit 1); TC-core-agent-panel-appendix `passed`. Real-path runs of the built `.build/debug` binary (build stage, c3d0cb2): roster `FLINT Lv 0 · 85/100 xp` + `computed from … (9 rows)`; `--profile` (review_verdict 30) `FLINT Lv 1 · 130/400 xp`; missing profile → `profile not found: /nope/missing.md (pass --profile <path>)` exit 1; `curve: linear` → `invalid character_config level_curve.curve: linear (1.0 accepts only "sqrt")` exit 1. Iteration 2 (review fix round): both GLM mediums fixed and pinned (M1 unquote/escapeString symmetry — `testQuotedScalarEscapesRoundTripByteStable` three-cycle stability for a quote+backslash value; M2 case-file literal restore, all 5 cases re-observed `passed` on the iteration-2 build), plus the cheap lows (total level math, validated config decoding, strict sub-sections, colon-bearing citation round-trip) — see the fix-round section above; suite 199/0. |

## Repository checks

`swift build && swift test` green after the build: 194 tests, 0
failures. A real-path run of the built `.build/debug` binary finished
the build stage (roster with the default scorecard; `--profile` driving
the computation; missing-profile and invalid-config plain errors, exit 1).
