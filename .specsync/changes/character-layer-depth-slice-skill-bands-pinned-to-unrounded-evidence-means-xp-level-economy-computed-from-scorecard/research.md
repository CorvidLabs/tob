---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: research
---

# Research

Current code (read-only investigation, base 8df3e20):

- **No character code exists in this checkout.** `rg -i 'character|agent
  status' Sources Tests` finds only incidental matches (vault agent notes,
  oMLX model names). There is no `Sources/TobKit/Character.swift` and no
  `agent` entry in `Tob.configuration.subcommands`
  (the `@main` struct's subcommand list, in the CLI entry file under
  `Sources/`: env,
  projects, status, doctor, vault, state, log, context, quest, guide,
  image, voice, hc, omlx, dashboard).
- **Scorecard adapter contract** is the committed extract
  `docs/evidence/flint-scores.jsonl` (9 Flint rows, 2026-11-20/21). Row
  shape: `ts`, `role` (worker/reviewer/writer), `task`, `repo`, `scores`
  (nullable 0–100: tool_calls, chough, specsync, hi, code, swift,
  gates_safety, review_accuracy, writing_accuracy), `minutes`,
  `tool_calls`, `tool_errors`, `confidence`, `notes`, `evidence`. The
  design doc's appendix recomputes Flint's block from exactly these rows
  (code 86.6 → 4, review 59.7 → 2, process pooled 76.4 → 4, writing 90
  n=2 capped 2; xp 85 = 1×40 + 3×15; level 0, xp_next 100) — the worked
  example is the golden test's expected values.
- **Profile front matter** (`agents/<model>/profile.md`, four profiles:
  flint, glm53, qwen38, inkling2): plain `key: value` lines plus flow
  lists/maps (`tags: [ … ]`, `agent_review: { … }`) and a
  `human_review: approved (Leif, …)` style value — not strict YAML, so the
  parser must be line-oriented and only the new `character:` /
  `character_config:` blocks (indented `key: value` pairs) are parsed
  structurally. `Vault.frontMatterTitle` (TobKit) shows the existing
  line-orientation precedent.
- **Real-path test pattern** (TOB-9): `Tests/TobKitTests/TobCommandTests.swift`
  drives the command the way it is really called — `parseAsRoot([...])`
  then `run()` with `captureStdout`, and `setenv("TOB_QUESTS", …)`
  overrides the data root (the `tob quest` pattern, `Sources/TobKit/Quest.swift`:
  root parameter + `$TOB_QUESTS`, default in the home directory). The
  character store follows it: root parameter + `$TOB_CHARACTERS_DIR`
  (default: the user-owned character-state directory under the home,
  named in design doc §11.5).
- **Repository checks**: this fledge config has no `fmt` or `lint` task;
  `swift build && swift test` is the check (143+ tests green at base).
- **Leak-guard precedent**: the seats-harness change (approved 2026-11-25)
  stores the redacted path in `affected_paths` and the real path in its
  change.md record note, per Leif's option-1 ruling (pi chat t14z,
  2026-11-25). This change follows the same handling for the CLI entry
  file.
