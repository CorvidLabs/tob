---
id: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
state: verifying
type: feature
base_commit: a8c86226f7602f4ee6e8c392a98b390af672df4d
---

# Update tob's model guide (orchestraSummary and docs/MODELS.md) to the current seated team: replace the retired Flint seat with Ternary-Bonsai-2.5-27B-mlx-2bit, correct the context-window wording, and lock the new seats in the wording-drift tests. Fixes Grok's 2026-12-08 MAJOR-2

## Intent

Update tob's model guide (orchestraSummary and docs/MODELS.md) to the current seated team: replace the retired Flint seat with Ternary-Bonsai-2.5-27B-mlx-2bit, correct the context-window wording, and lock the new seats in the wording-drift tests. Fixes Grok's 2026-12-08 MAJOR-2

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob guide models names Ternary-Bonsai-2.5-27B-mlx-2bit as the third seated model and mentions no Flint seats; docs/MODELS.md seats GLM-5.3-Flash, Qwen4-35B-A3B and Ternary-Bonsai with the current templates; the wording-drift tests assert the new seats; swift test passes

## No-spec Rationale

Not applicable
