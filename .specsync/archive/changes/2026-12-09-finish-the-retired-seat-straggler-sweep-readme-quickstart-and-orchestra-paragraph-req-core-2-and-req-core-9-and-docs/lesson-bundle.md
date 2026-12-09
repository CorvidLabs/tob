# Lesson bundle: finish-the-retired-seat-straggler-sweep-readme-quickstart-and-orchestra-paragraph-req-core-2-and-req-core-9-and-docs

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Finish the retired-seat straggler sweep: README quickstart and orchestra paragraph, REQ-core-2 and REQ-core-9, and docs/OMLX.md must describe the current served team (GLM-5.3-Flash, Qwen4-35B, Ternary-Bonsai) and team.toml roster, matching REQ-core-52 and the binary; found by Grok dogfood round 2
- **Kind**: Feature
- **Specs**: core
- **Paths**: README.md, docs/OMLX.md, CHANGELOG.md, Tests/TobKitTests/WordingDriftTests.swift, specs/core/, knowledge/
- **Acceptance**: Zero present-tense retired-seat references outside docs history/archives/tests/retired-lists: README quickstart names the current served models and shows a team.toml-based example; REQ-core-2 and REQ-core-9 agree with REQ-core-52 and the measured tob guide models output; docs/OMLX.md describes the current three-model orchestra; swift test green with an unchanged or higher count; WordingDriftTests updated where they pin the changed text

## Evidence

- Verification commit: `571e614aab084def45322a2b6a3c19886b7d8554`
- Base commit: `700b685430f27613b9dd58272fe93380d373eb01`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context — finish-the-retired-seat-straggler-sweep

## Why
Grok's read-only dogfood round 2 (2026-12-08, report `/tmp/grok-dogfood-2-report/REPORT.md`)
verified the whole team-roster-as-config cycle clean and found one MAJOR: the front-door
text still seats retired models in present tense. The running binary is correct
(REQ-core-52); the README, REQ-core-2, REQ-core-9, and docs/OMLX.md disagree with it.

## Scope
- README.md quickstart + orchestra paragraph + examples
- specs/core/requirements.md REQ-core-2, REQ-core-9 (deltas written in deltas/core.md)
- docs/OMLX.md opening + ready-dir example
- WordingDriftTests / any pins on changed text
- Out of scope: archives, .specsync/archive, agents/, knowledge/, research/, the
  retired-list strings in TeamRoster.swift and glm53-orchestrator.md (those are the
  retired list the guide is supposed to print).

## Approval status
Definition approved (digest-pinned) — Leif pre-authorized the flow; the build gate and
review gate come after the worker lands the diff.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-2 | swift test suite green; tob env render matches roster |
| REQ-core-9 | swift test suite green; tob guide models launch examples name only mirrored templates |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.

## Where these lessons go

- `specs/core/context.md`
