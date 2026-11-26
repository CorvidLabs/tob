---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: tasks
---

# Tasks

- [x] T1 `ScorecardRow` decode (adapter contract, optional fields) + old-input test on the committed extract
- [x] T2 `LevelCurve` (curve/base config, formula, validation) + boundary tests (0/99/100/399/400/899/900/10000, −100 clamp, base 25, bad curve)
- [x] T3 Skill bands (field mapping, pooled process, unrounded mean, exact boundaries, n<3 cap) + flint-extract golden (4/4/2/2-capped/0) + rounding-trap pin
- [x] T4 XP economy (awards, thresholds) + flint-extract golden (85 = 1×40 + 3×15; chough-10 row earns nothing; writer rows earn nothing)
- [x] T5 Stats + provenance (citations, empty-list = unknown) + flint-extract golden (0.60 / nulls / tasks_completed 1; review cites the 3 rows)
- [x] T6 Front-matter `character_config:`/`character:` parse/emit + byte-identical round-trip test
- [x] T7 `CharacterStore` (TOB_CHARACTERS_DIR) + `CharacterPanel` (glyph sets, sort, padding, log line) + golden panel test (default + `--ascii`)
- [x] T8 `agent status` command in the CLI entry file (register + parse + run + unknown-name/missing-root errors) + real-path handler tests (`parseAsRoot` + `run()` with the env root)
- [x] T9 Changelog entry `changelog.d/2026-11-26-<change-id>.md`; design doc §11 already written design-first
- [x] T10 `swift build && swift test` green; `chough cases run` for the bound core.character cases (see testing.md)

Plain text, not checkboxes (they would block `change check`):

- Human gate: "Scope approval of this change" must be recorded before T1
  (this session parked at the gate, 2026-11-26).
- Chough cases: `core.character.cases.toml` is written in this change's
  folder at `.chough/cases/` during T7; the cases run in the test stage
  after implementation (run or record, per the testing stage contract).
