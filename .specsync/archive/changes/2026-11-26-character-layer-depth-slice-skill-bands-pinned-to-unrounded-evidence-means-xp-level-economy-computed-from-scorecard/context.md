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
