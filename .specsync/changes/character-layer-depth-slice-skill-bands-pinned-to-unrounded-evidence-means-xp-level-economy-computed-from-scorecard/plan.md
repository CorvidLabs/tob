---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: plan
---

# Plan

## Approach

One new pure-compute module, one thin command, one test file.

1. `Sources/TobKit/Character.swift` (new, the whole engine):
   - `ScorecardRow` — JSONL row decode (the committed extract is the
     adapter contract; `test_pass_rate` and friends are optional fields,
     so old stores read unchanged).
   - `LevelCurve` — `curve`/`base` from the `character_config:` block,
     `level(forXp:)` = `floor(sqrt(max(0, xp) / base))`, `xpNext(forLevel:)`
     = `base × (level + 1)²`; validation: `curve` must be `sqrt`, `base`
     a positive int.
   - `CharacterSkillBand` — the five skills, field mapping, pooled
     `process`, unrounded mean, bands with exact boundaries (65/75/90
     belong to the upper band), the n<3 cap at 2.
   - `CharacterXP` — award table with configurable values; review-verdict
     rows (`review_accuracy` non-null) and completion rows (`chough >=
     completion_min_chough`); provenance per award and per stat/skill.
   - `CharacterStats` — the five stats (§11.3), nulls with empty
     provenance lists.
   - `CharacterBlock` — the §3 computed shape (computed, level, xp,
     xp_next, skills, stats, provenance).
   - `CharacterFrontMatter` — parse/emit the profile front matter with the
     two new blocks (byte-identical round-trip; unknown block keys are a
     plain error).
   - `CharacterStore` — `$TOB_CHARACTERS_DIR` (default: the user-owned
     character-state directory under the home, named in design doc
     §11.5): list characters, load
     `<name>/profile.md` + `<name>/scores.jsonl`, compute the block.
   - `CharacterPanel` — render the sheet (default glyphs + `--ascii`
     mapping), the one-line roster form, and the `--json` encoding.
2. The CLI entry file (the package's `@main` source under `Sources/`;
   redacted in `affected_paths`): add the `agent` subcommand group and
   the `status` sub-subcommand (`--panel <name>`, `--ascii`, `--json`)
   that calls the store/panel functions; register it in
   `Tob.configuration.subcommands` (REQ-core-1's list grows with
   `agent`).
3. `Tests/TobKitTests/CharacterTests.swift` (new): the test list in
   testing.md, including the real-path command tests (`parseAsRoot` +
   `run()` with `setenv`'d root, the `tob quest` pattern).

## Out of scope

- The tob-witnessed ledger (§6), `--explain <stat>`, and the
  `agent update` writer: the computed block is never written anywhere by
  this change, not into tracked `profile.md` files (deferred per §3) and
  not into the user state store (the writer is a later slice).
- Parties, guilds, the dashboard roster page, the morning report (§7):
  separate work.
- Non-`sqrt` level curves (linear, season resets): the design's §9 open
  question for Leif; the schema reserves the `curve` field, 1.0 accepts
  only `sqrt`.
- The README command table row for `agent status`: not in the declared
  paths; a follow-up docs change when the command family ships wider.
- GLM-as-game-master delegation XP (§9 open question): no rule, no code.

## Steps

1. (S) ScorecardRow decode + LevelCurve + band math in
   `Character.swift`; boundary/band/cap tests red → green (the module
   does not exist at base, so every new test is red by absence; the
   old-input test additionally guards the extract's existing rows).
2. (M) XP economy + stats + provenance; flint-extract golden values
   (appendix: 85 / level 0 / skills 4-4-2-2-0 / 0.60 / nulls / 1).
3. (M) Front-matter parse/emit for `character_config:` + `character:`
   with the byte-identical round-trip test.
4. (M) CharacterStore + CharacterPanel (glyph sets, sort order, header
   padding, log line) + the golden-panel tests.
5. (S) The `agent status` command in the CLI entry file (register,
   parse, run, errors) + real-path handler tests.
6. (S) Design doc §11 is already written (design-first); changelog entry
   `changelog.d/2026-11-26-<change-id>.md`; `swift build && swift test`.

One worker (this session) does the whole slice — the files are shared
(seam is the one module), no fork.

## Estimate

Timing history is too thin (this session is the only sample
`chough timing` reads; it reports no prior stages), so relative size
only, no ranges: T1–T3 small (pure math, one test file), T4–T6 medium
(the evidence rules and the byte-stable emitter), T7–T8 medium (render
+ command wiring, the golden test is the risk), T9–T10 small. Main
uncertainty: the front-matter emitter's byte-stability on re-emit — the
round-trip test decides it in one pass.

## Risks

- Band boundary semantics: §4 phrases the bands as integers (50–64,
  65–74, 75–89); over real means the delta fixes the reading (exactly 65
  → 3, exactly 75 → 4, exactly 90 → 5). If Leif's taste differs, it is a
  one-constant fix inside the approved schema, flagged in the scope
  report.
- The completion threshold (`completion_min_chough` 50) is the
  deterministic proxy for the ledger rule's "reached done" (the
  LEFT-UNCOMMITTED row, chough 10, must earn nothing; the #55 row,
  chough 60, must earn 40). It is documented in §11.3 and flagged in the
  scope report; the ledger replaces it when it ships.
- The front-matter emitter must be byte-stable on re-emit; the test
  pins it, and the parser ignores (passes through) the unstructured
  values (`human_review: approved (Leif, …)`) it does not own.
- Redacted path record: the declared path
  `Sources/<redacted:host-name>/<redacted:host-name>.swift` is a known
  leak-guard false positive (host name collides with the tool name);
  ownership checks run against the stored (redacted) form, per the
  seats-harness precedent.
- Golden output is strict: any glyph or spacing drift fails the test —
  that is the point; the design doc §11.5 is the reference.

## Constraints consulted

- REQ-core-1 (subcommand list, version, help contract) — modified by this
  delta; TOB-1/TOB-2/TOB-5/TOB-6/TOB-8/TOB-9 from the HI intent family
  file under `hi/`.
- `docs/DESIGN-character-layer.md` §1 (evidence or null, never invented),
  §3 (computed block shape; not written into tracked profiles by this
  slice), §4 (award table, level formula, monotonicity — the slice
  computes fresh, so the display-only formula branch suffices), §6
  (provenance; the ledger is the later award source), appendix (Flint's
  worked values = the golden tests).
- The q-4-1 story's ordering note ("when the character panel lands
  REQ-core-26/27, order the core requirements file 23,…,28"): v0 never
  landed, so this change takes the next free numbers (29/30) after the
  current maximum (28) and appends; no reordering of existing entries.
- Open chough bug 2026-11-22 (leak guard flags the repo's own directory
  name in declared paths) + Leif's option-1 ruling (pi chat t14z,
  2026-11-25): redacted entry + real path in the change records.
