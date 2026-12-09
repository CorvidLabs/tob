# Lesson bundle: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Update tob's model guide (orchestraSummary and docs/MODELS.md) to the current seated team: replace the retired Flint seat with Ternary-Bonsai-2.5-27B-mlx-2bit, correct the context-window wording, and lock the new seats in the wording-drift tests. Fixes Grok's 2026-12-08 MAJOR-2
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/TobKit.swift, docs/MODELS.md, Tests/TobKitTests/WordingDriftTests.swift, specs/core/
- **Acceptance**: tob guide models names Ternary-Bonsai-2.5-27B-mlx-2bit as the third seated model and mentions no Flint seats; docs/MODELS.md seats GLM-5.3-Flash, Qwen4-35B-A3B and Ternary-Bonsai with the current templates; the wording-drift tests assert the new seats; swift test passes

## Evidence

- Verification commit: `bb9e41a4f7bbf960e49aaf65560de6495b91e7fe`
- Base commit: `a8c86226f7602f4ee6e8c392a98b390af672df4d`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

`tob guide models` (Sources/TobKit/TobKit.swift `orchestraSummary`) and
`docs/MODELS.md` still seat Flint (`omlx/flint-oQ4e`,
`flint-worker`/`flint-reviewer`). Flint's weights were deleted on Leif's order
(2026-12-06, "I NEED to replace and remove Flint"); the live server serves
GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and
Ternary-Bonsai-2.5-27B-mlx-2bit (the short name `Ternary-Bonsai-2.5-27B`
returns 404). Found by Grok's read-only test (2026-12-08, MAJOR-2, recorded in
the vault backlog). The wording-drift test
`testGuideModelsLaunchBlockNamesOnlyCurrentSeats` locks seats that are absent
from the guide, so the suite cannot catch this class of drift; it must name the
new seats. The context line ("256K windows (262,144)") is also wrong for
GLM/Qwen: the server reports `max_model_len` 1048576 for both, 262144 for
Ternary. docs/MODELS.md additionally still names Qwen3.8-27B (retired and
deleted 2026-12-04) and omits the DeepSeek worker swap history.

## From the change's testing.md

# Testing

## Verification

1. `swift test` green, including the updated WordingDriftTests.
2. `tob guide models` output matches the live server's three ids
   (`tob omlx status --json` cross-check).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-52 | swift test WordingDriftTests (new assertions); tob guide models output vs tob omlx status --json |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.

## Where these lessons go

- `specs/core/context.md`
