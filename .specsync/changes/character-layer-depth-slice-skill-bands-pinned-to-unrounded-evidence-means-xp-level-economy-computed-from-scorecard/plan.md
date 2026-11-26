# Plan

## Approach

Depth only, on the merged v0. Pure compute first, then the one CLI
option, then tests. No new files in `Sources/` (extend
`Character.swift` and the `agent` handler in the CLI entry file).

1. `CharacterConfig` + validating init + `CharacterMath`
   `level(forXp:base:)` / `xpNext(forLevel:base:)` (old functions
   delegate).
2. `CharacterCompute.state(..., config:)`: configurable awards,
   `test_pass_rate` from evidence, row-level provenance on every stat +
   `tasksCompletedProvenance`.
3. `CharacterFrontMatter`: parse `character_config:` → `CharacterConfig`,
   parse `character:` block → `CharacterBlock` (design §3 shape);
   `emit(...)`; strict-inside-block, lenient-outside; idempotent
   round-trip.
4. CLI: `--profile` option (parse file, plain errors); sheet changes
   (per-stat provenance lines; dynamic `tests` stat); JSON
   `tasksCompleted`.
5. Tests: unrounded boundary pins + rounding traps; curve boundaries
   (default + configured base + invalid configs); award-config
   changes; provenance row pins on the real extract + synthetic
   `test_pass_rate` store; front-matter round-trip; golden panel
   (default + `--ascii`) via the real `parseAsRoot` path.
6. Update the two v0 tests whose expectations the depth contract
   intentionally changes (provenance line format; nothing else).
7. `changelog.d/` entry; design doc §11 corrections (renderer reality:
   fixed skill order, zeros included, `·` → `-`, row-level citations,
   `--profile`); `.chough/cases` case for the panel golden (v0 recorded
   `TC-core-agent-panel-appendix/render` — the depth adds its own case
   id).

## Out of scope

- Ledger citation kinds (`chough:`, `review:`, `decision:`) — grammar
  only; the ledger is a separate slice.
- `gate_discipline`/`throughput_tok_s` values — null without a cited
  decision record (TOB-9).
- Writing `character:` blocks into a tracked `profile.md` — the command
  stays read-only; round-trip is in-memory.
- Skill provenance — design §3 puts provenance on stat lines; skills'
  input rows are recoverable from the scorecard + the §11.3 mapping.
- Persona/identity resolution, other scorecards, new subcommands.
- Re-skinning v0's layout (order, zero skills, `·` glyphs): the golden
  test pins what v0 does; restyling is a taste change for a later
  approved change.

## Steps

1. TobKit config + math (no behavior change to defaults).
2. TobKit compute (config-driven, provenance, test_pass_rate).
3. TobKit front matter (parse/emit/round-trip).
4. CLI `--profile` + sheet changes + JSON.
5. Tests (new + the two intentional v0 updates).
6. Docs/changelog/case.

## Risks

- Locale/rounding: `rounded1` display strings are locale-formatted
  (v0 behavior, display only); the golden test runs in the repo's test
  locale — pin expected strings from an actual run, never hand-typed
  from arithmetic.
- The v0 real-path test asserts the old provenance line; the update is
  part of this change (the delta documents it as the REQ-core-27
  modification).
- `affected_paths` over-declares directories (base moved; leak guard
  blocks the literal CLI path) — recorded in `context.md`; scope freeze
  covers more paths than the build touches.

## Constraints consulted

- Read-only command; no writes anywhere.
- Plain errors, exit 1, named values.
- ASCII-locale-safe default output; `--ascii` byte-<0x80.
- No network.
- The literal CLI entry path must not appear in any chough argument on
  this host (leak guard); it may appear in repo files (code, tests,
  this change's records).
