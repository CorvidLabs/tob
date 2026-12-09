---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
module: core
---

# Delta — core

## MODIFIED

### REQUIREMENT REQ-core-52

**The model-team roster SHALL live in the tob config directory's team.toml;
product code SHALL NOT hardcode seat rows.** The shipped default team (written
by `tob onboard`, rendered when the file is absent) is
`GLM-5.3-Flash-oQ4e-mtp` (orchestrator · 2nd review, template
`glm53-orchestrator`), `Qwen4-35B-A3B-oQ6e-mtp` (general agent · reviewer ·
checker · default, templates `qwen4-*`), and `Ternary-Bonsai-2.5-27B-mlx-2bit`
(worker, template `bonsai-worker`; the full id — the short name 404s). Guide
and doc surfaces SHALL name exactly the roster the file carries, using the
ids the server publishes; a row naming an unserved model SHALL be rendered as
unseated, not silently dropped.

**Acceptance Criteria:**

1. `tob guide models` output is byte-derived from the loaded roster (test:
   edit the file, output follows).
2. No seat rows are hardcoded in Sources; grep for the served ids finds only
   the shipped default constant and tests.
3. swift test green including the new loader tests.

## Implementation notes (2026-12-09, worker, uncommitted — tree left for review)

- **`herdr-templates/` mirror synced (file beyond the original sweep list).**
  The live test (`OnboardLiveTests`) seeds the sandboxed HOME's herdr templates
  from the repo mirror; the mirror was stale (flint-*, qwen38-*, deepseek-*,
  glm53-lead — retired eras) and lacked `bonsai-worker.md`, so the re-pinned
  live flow's spawn failed. Synced to the machine's current team set (repo
  convention per CHANGELOG: "`herdr-templates/` are synced with the live
  templates"): removed 10 retired-era files, added 7 current (bonsai-*,
  glm53-planner, qwen4-*); vault seats excluded (not model-team seats).
- **AC2 vs the straggler sweep.** Served ids in Sources now appear only in the
  shipped default constant (`TeamRoster.defaultTeam`), the file-shape doc
  comment, tests, and the Harness/AgentCommandHarness doc examples — the sweep
  required those examples to name the current template, whose command line
  carries the served id. No rendered seat row is hardcoded anywhere.
- **Live green-flow test skips honestly on this machine.** After the mirror
  fix the spawn resolves; the seat then blocks on its pi permission dialog
  (the sandboxed HOME carries no operator pi permissions) and the test's
  designed skip gate fires — pre-existing machine state, not a code failure
  (Dec 2–3 `/tmp/onb-*` sandbox remnants carry `.pi/agent/trust.json`, the
  same signature). At HEAD the live test could not pass either: the machine's
  `flint-worker` template and Flint's weights were deleted 2026-12-06.
- **`research.md`'s "existing TOMLDecoder dependency" is outdated.** No TOML
  library exists in the package graph; the loader is a hand-rolled line parser
  mirroring `SeatsConfig.swift`'s established pattern (fail closed, plain
  messages).
- **Default qwen role is `reviewer`** (not `general`, which is not a party
  role in `PartyCasting.normalizedRole`) so an onboard-generated seat casts
  into a party; the seat string still carries "general agent · ... · default".
- **Checks (real exit codes):** `swift test` exit 0 — 603 tests, 0 failures,
  1 skip (the live green-flow, above). `python3 tools/lint_limits.py` exit 1 —
  pre-existing at HEAD (`EvidenceLedger.swift` 872 > 800 lines, untouched by
  this change; splitting it is out of this change's scope). Real-path
  `tob env` and `tob guide models` against the machine's real config (no
  team.toml) both exit 0 and render the shipped default.
