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
