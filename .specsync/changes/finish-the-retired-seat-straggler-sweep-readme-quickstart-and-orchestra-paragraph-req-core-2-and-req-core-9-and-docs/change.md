---
id: finish-the-retired-seat-straggler-sweep-readme-quickstart-and-orchestra-paragraph-req-core-2-and-req-core-9-and-docs
state: verifying
type: feature
base_commit: 700b685430f27613b9dd58272fe93380d373eb01
---

# Finish the retired-seat straggler sweep: README quickstart and orchestra paragraph, REQ-core-2 and REQ-core-9, and docs/OMLX.md must describe the current served team (GLM-5.3-Flash, Qwen4-35B, Ternary-Bonsai) and team.toml roster, matching REQ-core-52 and the binary; found by Grok dogfood round 2

## Intent

Finish the retired-seat straggler sweep: README quickstart and orchestra paragraph, REQ-core-2 and REQ-core-9, and docs/OMLX.md must describe the current served team (GLM-5.3-Flash, Qwen4-35B, Ternary-Bonsai) and team.toml roster, matching REQ-core-52 and the binary; found by Grok dogfood round 2

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Zero present-tense retired-seat references outside docs history/archives/tests/retired-lists: README quickstart names the current served models and shows a team.toml-based example; REQ-core-2 and REQ-core-9 agree with REQ-core-52 and the measured tob guide models output; docs/OMLX.md describes the current three-model orchestra; swift test green with an unchanged or higher count; WordingDriftTests updated where they pin the changed text

## No-spec Rationale

Not applicable
