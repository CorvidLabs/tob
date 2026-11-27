# Lesson bundle: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Character layer depth slice: skill bands pinned to unrounded evidence means, XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next), per-stat provenance in the profile front-matter schema, with level-curve boundary, provenance round-trip and golden panel tests
- **Kind**: Feature
- **Specs**: core
- **Paths**: .chough/cases/core.agent-panel.cases.toml, .chough/cases/core.character.cases.toml, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/accepted-state.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/approvals.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/change.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/context.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/deltas/core.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/docs.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/finalization.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/lesson-bundle.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/plan.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/requirements.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/review-attempts.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/review.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/state.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/tasks.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/testing.md, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/verification-attempts.json, .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/verification.json, README.md, Sources/TobKit/Character.swift, Sources/TobKit/Harness.swift, Sources/TobKit/Hc.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Seat.swift, Sources/tob/Tob.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/HarnessRealPathTests.swift, changelog.d/2026-11-25-agent-character-panels.md, changelog.d/2026-11-26-character-panel-depth-config-provenance.md, docs/DESIGN-character-layer.md, docs/DESIGN-harness-layer.md, knowledge/journal/2026-11-25-implement-approved-seats-harness-change-t2-t6.md, knowledge/journal/2026-11-25-implement-character-panel-v0.md, specs/core/core.spec.md, specs/core/history/character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard.md, specs/core/history/seats-harness.md, specs/core/history/tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer.md, specs/core/requirements.md
- **Acceptance**: Depth slice on the merged character-panel v0 (q-18), building on Sources/TobKit/Character.swift. Unrounded bands pinned: band(forMean:) returns 1/2/3/4/5 at 49.9/50.0/65.0/75.0/90.0 and 2/3/4 at 64.9/74.9/89.9 (a mean of exactly 65, 75, 90 belongs to bands 3, 4, 5); a row set whose unrounded code mean is 74.9 computes skill level 3 even though its 1-decimal display rounds to 75.0, and mean 64.5 computes 2 (a rounded 65 would be 3); the flint extract's pooled process mean (76.4 over 14 values) computes 4; the cap applies to every skill with fewer than 3 scored rows (v0 code deviates for process/testing; align and test). Level-curve config: character_config level_curve {curve, base} and xp_awards {completion, review_verdict, completion_min_chough} in the profile front matter (design 11.1/11.2) parse and validate (curve sqrt only, base positive integer, plain errors naming the bad value), and drive level and xp-to-next; default sqrt/100 reproduces v0 exactly on the committed extract (xp 85, level 0, xp_next 100); boundaries xp 0/99/100/399/400/899/900/10000 -> 0/0/1/1/2/2/3/10 with next 100/100/400/400/900/900/1600/12100; base 25 gives xp 25 -> level 1 next 100; negative xp clamps. Award config drives the economy: flint rows with review_verdict 30 compute xp 130; completion_min_chough 10 makes the chough-10 row complete and xp 125. Provenance: review_accuracy cites exactly the three reviewer rows as scorecard:<file>:1:2026-11-20 20:30, :2:2026-11-20 21:10, :7:2026-11-21 01:25; tasks_completed cites exactly scorecard:<file>:8:2026-11-21 10:05; synthetic rows carrying test_pass_rate compute the 0-1 mean (two decimals) with row citations; the committed extract still computes test_pass_rate null with an empty list; every null stat carries an empty list. Front-matter round-trip: a profile front matter with hand-written keys plus full character: (design 3 shape) and character_config: blocks parses and re-emits byte-stable idempotent (canonical text re-emits byte-identical; a malformed block is a plain error; stored v0 JSON decodes leniently). Golden panel: --panel flint on the committed extract renders exactly the design 11.5 sheet (roster FLINT Lv 0 · 85/100 xp; skills in fixed order incl. testing 0; stats review-accuracy 60% · tests n/a · gate-discipline n/a · throughput n/a; per-stat provenance lines; party: none; log line from the newest row), default glyphs and strict --ascii (no byte >= 0x80). --profile: a temp profile with review_verdict 30 renders 130/400 xp; missing file and invalid config are plain errors. --json gains tasksCompleted and tasksCompletedProvenance. v0 behavior on old inputs is otherwise unchanged (roster, party, log, stale marker, read-only, unknown panel).

## Evidence

- Verification commit: `a5f71a2213834e513bdad4707a2c1236e045bd8a`
- Base commit: `8df3e203d9c509a7e2354a6df0461ce0701816d5`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

## Task (as issued, quest q-10)

1. **Unrounded bands.** Skill bands from the unrounded scorecard mean. The v0 panel's
   code mean is 86.6 in the committed extract, which rounds to 86.5 — the band must be
   computed from 86.6 (band 4), never from the rounded display value.
2. **XP/level economy from scorecard rows.** Define the level curve (config in the
   profile schema, documented) and compute level + xp-to-next from existing scorecard
   data.
3. **Per-stat provenance in the profile front-matter schema.** Every stat line cites
   its source (chough sessions, review verdicts, scorecard rows).
4. **Tests.** Level-curve boundaries, provenance round-trip, golden panel output.

## Base moved — scope narrowed (2026-11-26)

The branch was rebased onto current main, where the character-panel v0 (quest q-18,
orchestrator-driven, archived change
`2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-l`)
landed as merge `5d84dc9`. The claimed v0 in this checkout now exists:
`Sources/TobKit/Character.swift` (684 lines), the `agent` subcommand in the
CLI entry file (the host-name-collision path — see the Base/declared-paths
note below), and `Tests/TobKitTests/CharacterTests.swift` (518 lines).
The change is therefore **depth only**, building on v0:

- v0 already has: band functions (unrounded), award constants,
  `level(forXp:)` on the base-100 sqrt curve, the roster/panel/log render,
  `--panel`/`--ascii`/`--scorecard`/`--json`, the real-path golden test,
  and the read-only guarantee.
- v0 lacks (this change adds): config for curve/base/awards (hard-coded);
  row-level provenance (the panel shows the scorecard path + row count only);
  `test_pass_rate` computed from evidence (hard-coded nil); the
  `character`/`character_config` front-matter blocks; the unrounded-boundary,
  curve-boundary, round-trip and golden-panel tests of the task.
- The CLI entry file is touched for one small option (`--profile`). The
  change ID/title keep the original v0-era slug (not re-answerable natively);
  the re-answered `acceptance_criteria` and the delta define the scope.

## Where the evidence lives

- `docs/evidence/flint-scores.jsonl` — committed extract (9 rows):
  rows 1, 2, 7 are `reviewer` rows (review_accuracy 65/44/70);
  rows 3, 4, 5, 8, 9 are `worker` rows (chough 10 / nil / nil / 60 / nil);
  row 6 is `writer`. Expected v0 numbers (must hold): xp 85
  (1 × 40 completion + 3 × 15 review verdicts), level 0, xp-to-next 100,
  skills code 4 / review 2 / process 4 / writing 2 (capped n=2) / testing 0,
  review_accuracy 0.60, tasks_completed 1.
- `.chough/sessions/2026-11-26-q-10-depth/session.md` — this session.
- Prior change records: `.specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-l/`.

## Out of scope

- Ledger wiring (`chough:`, `review:`, `decision:` citation kinds are grammar only).
- `gate_discipline`/`throughput_tok_s` values (null without a cited decision
  record; absence of evidence is null, never an invented number — TOB-9).
- File writing: `tob agent status` stays read-only; `character:`/`character_config:`
  blocks are parsed and re-emitted in memory (round-trip tested), never written
  to a tracked `profile.md`.
- Persona/identity resolution beyond v0 (the identity stays a single configured
  name or a bare configured name (not a persona)).
- Other characters' scorecards; other modules (harness, dashboard, CLI surface
  beyond the one option).
- The v0 CLI's `--scorecard` defaulting stays as merged (default store path
  `TOB_CHARACTERS` flat files; `--scorecard` overrides).

## Base/declared-paths note

The recorded `base_commit` (8df3e20) predates the v0 merge; the ownership
check therefore reports the v0/seats-harness files as "changed since base"
and its Fix line requires them in `affected_paths`. The literal path of the
CLI entry file cannot pass the chough CLI on this host (leak guard refuses
the host-name collision in the argument — recorded chough bug, see
`research.md`), so `affected_paths` declares the `Sources` directory
prefix (plus `Tests`, `docs`, `specs/core`, `knowledge/journal`,
`.specsync/archive`) covering those base-diff files. `chough change ready`
reports "Nothing is missing" (exit 0) on that declaration.

## From the change's design.md

# Design (depth on the merged v0)

Build on `Sources/TobKit/Character.swift` as merged in base (`5d84dc9`).
No renderer rework beyond the two sheet changes (per-stat provenance
lines; dynamic `tests` stat). CLI: one new option in the `agent`
subcommand handler.

## 1. `CharacterConfig` (new, TobKit)

```swift
public struct CharacterConfig: Sendable, Equatable, Codable {
    public let curve: String        // "sqrt" (1.0; anything else → badConfig)
    public let base: Int            // > 0; default 100
    public let completionAward: Int // default 40, ≥ 0
    public let reviewVerdictAward: Int // default 15, ≥ 0
    public let completionMinChough: Int // default 50, 0...100
    public static let `default` = CharacterConfig(
        curve: "sqrt", base: 100,
        completionAward: 40, reviewVerdictAward: 15,
        completionMinChough: 50)
    public init(...) // validating init; `characterConfig(curve:base:...)`
}
```

- Validation (plain `CharacterError.badConfig` with the bad value's name,
  no silent fallback): `curve != "sqrt"`; `base <= 0`; any award `< 0`;
  `completionMinChough` outside 0...100.
- `CharacterMath.level(forXp:base:)` / `xpNext(forLevel:base:)` added;
  the existing `level(forXp:)` delegates with base 100 (v0 callers keep
  compiling).

## 2. Compute (modified `CharacterCompute.state`)

```swift
public static func state(
    character: Character, rows: [ScorecardRow],
    source: CharacterSource,
    config: CharacterConfig = .default,
    now: Date = Date()
) -> CharacterState
```

- Awards: worker row, `chough != nil && chough >= config.completionMinChough`,
  deduplicated per `task` (v0 rule) → `+config.completionAward`;
  `role == "reviewer"` → `+config.reviewVerdictAward` (v0 semantics, values
  from config).
- `level`/`xpToNext` via `CharacterMath` with `config.base`.
- `test_pass_rate` stat: rows with non-nil `test_pass_rate` → mean/100
  (two decimals), provenance = those rows' citations; otherwise nil with
  `[]` (v0 committed-extract behavior preserved).
- Cap: `capped: rowCount > 0 && rowCount < 3` for **all** skills
  (v0 sets `false` for process/testing, deviating from the universal cap
  the v0 requirement already states; align the code, test it).
- Provenance: every stat gets row-level citations
  `scorecard:<file>:<row>:<ts>` (1-based row, row's own `ts` string,
  `<file>` = the loaded path): `review_accuracy` ← reviewer rows;
  `test_pass_rate` ← rows carrying the field; `gate_discipline`/
  `throughput_tok_s` ← `[]` (null, no cited record yet);
  `tasksCompletedProvenance` (new field on `CharacterState`, lenient
  decode default `[]`) ← completion rows.
- Old call sites keep compiling (default parameters).

## 3. Front matter (new — v0 has none)

`Character.seated` is a hard-coded static and v0 parses no profile or
front matter at all. New in TobKit:

```swift
public struct CharacterFrontMatter: Sendable, Equatable {
    public let handWritten: [CharacterFrontMatterEntry] // opaque, preserved
    public let config: CharacterConfig?
    public let character: CharacterBlock?
}
public enum CharacterFrontMatterParser {
    public static func parse(_ text: String) throws -> CharacterFrontMatter
    public static func emit(_ matter: CharacterFrontMatter) -> String
}
```

- `character_config:` block (design §11.1 shape — `level_curve:` `curve`/
  `base`, nested `xp_awards:` `completion`/`review_verdict`/
  `completion_min_chough`) maps to the flat `CharacterConfig`; absent
  keys take defaults; a present block validates (`curve: sqrt` only,
  `base > 0`, awards ≥ 0, `completion_min_chough` 0...100) — a bad value
  is a plain error naming the key and value.
- `character:` block: **exactly the design §3 shape** — `computed`,
  `level`, `xp`, `xp_next`, `skills` (five, `capped`/`n` when capped),
  `stats` (five: `review_accuracy`, `test_pass_rate`, `gate_discipline`,
  `throughput_tok_s`, `tasks_completed`), `provenance` (five keys,
  citation lists; empty list → `[]`).
- Unknown hand-written keys pass through opaque (byte-stable on re-emit);
  unknown keys **inside** `character:`/`character_config:` → plain error
  (structured blocks are strict). Duplicate key in a block → plain error.
- `emit` renders the canonical form (2-space indent, fixed key order
  within blocks, hand-written entries in original order; citation lists as
  inline `["a", "b"]` or `[]`).
- Round-trip contract: for every parseable text `t`,
  `emit(parse(emit(parse(t)))) == emit(parse(t))`, and canonical text
  re-emits byte-identical. (The parser is lenient about surrounding
  whitespace; the emitter is canonical — idempotency, not raw-text
  identity, is the contract.)
- The command never writes a profile: `--profile` reads; `character:`
  blocks are not written into tracked files in this slice (design §3:
  deferred).

## 4. CLI (one option) + renderer (TobKit sheet changes)

- `tob agent status [--panel NAME] [--scorecard PATH …] [--profile PATH]
  [--json] [--ascii]`.
- `--profile PATH`: read the file (missing → plain error naming the path),
  `CharacterFrontMatterParser.parse` (error → plain error), use
  `config ?? .default`; invalid config → plain error naming the bad
  value. No `--profile` → `.default` (v0 numbers unchanged). Applied in
  both the `--panel` branch and the roster branch (config affects level/
  xp for every line rendered).
- Sheet changes in `CharacterPanelRenderer.panelLines` (TobKit):
  - provenance section: one line per stat with a non-empty citation list,
    in stat order: `│          <stat_name>: <c1>, <c2>, …`; then
    `│          tasks_completed: <…>` when it has citations. Replaces the
    v0 single `provenance: <path>` line.
  - stats line: `tests <pct>%` when `test_pass_rate` has a value (the
    same whole-percent `percent` helper), else `tests n/a`.
- `CharacterPanelJSONEntry` gains `tasksCompleted: Int` and
  `tasksCompletedProvenance: [String]`; per-stat provenance lists now
  carry row-level citations. Strict decode keeps old fields.

## 5. Errors

All plain text, exit 1, name the offending value/path:
`badConfig(key: value)` for config; profile file missing/invalid. No
stack traces, no invented data.

## 6. What deliberately does not change

- Band function, skill mapping/pooling, roster/party/log semantics,
  `--scorecard` defaulting, read-only file behavior, `asciiify` glyph
  map (including `·` → `-`), the `TOB_CHARACTERS` flat-file store.
- `specs/core/core.spec.md` module listing (the file set is unchanged).

## From the change's testing.md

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

GLM second-family review blocked with two mediums (scratch review
report outside the repo; both verified by Leif). Fixed and pinned:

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

## Where these lessons go

- `specs/core/context.md`
