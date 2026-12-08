---
change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
artifact: plan
---

# Plan

## Approach

Rewrite `orchestraSummary` in Sources/TobKit/TobKit.swift: worker seat becomes
`omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` with `bonsai-worker`/`bonsai-reviewer`
templates, council names Ternary (Bitnet), the context line states the real
windows (GLM/Qwen 1M native, Ternary 262,144; Pi sits at 256K), retired list
gains Flint (2026-12-06) and Qwen3.8 (2026-12-04). Update
docs/MODELS.md to the same team (tables, per-model sections, tool matrix,
templates, context-window table). Update
`testGuideModelsLaunchBlockNamesOnlyCurrentSeats` to assert the current seats
(Ternary/bonsai present, flint absent).

## Out of scope

- Any other guide subcommand or dashboard text not naming the model team.
- Pi provider settings files (outside the repo).

## Steps

1. Rewrite orchestraSummary; run `tob guide models` locally.
2. Rewrite docs/MODELS.md seated-model content.
3. Update the wording-drift test; swift test green.
4. Drive the change through verification, review, ship.

## Risks

- The drift test asserts exact strings; keep assertions on seat names, not
  full sentences, so wording can evolve.

## Constraints consulted

- Leif's team decisions (2026-12-04 Qwen3.8→Qwen4-35B swap; 2026-12-06 "replace
  and remove Flint"; 2026-11-21 languages/context decisions) as recorded in
  the agent rules and the vault model-team note.
