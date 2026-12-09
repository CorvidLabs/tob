---
change: finish-the-retired-seat-straggler-sweep-readme-quickstart-and-orchestra-paragraph-req-core-2-and-req-core-9-and-docs
artifact: plan
---

# Plan

## Approach
Text-only correction pass: point README, REQ-core-2/9, and docs/OMLX.md at the served
team and team.toml flow, matching REQ-core-52 and the measured binary output. Tests
re-pinned where they pinned the old text.

## Out of scope
Archives, agents/, knowledge/, research/, docs/MODELS.md history sections, the retired
lists in TeamRoster.swift / glm53-orchestrator.md, the machine's tob.toml (handled
separately by hand edit), oMLX server behavior.

## Steps
1. README.md present-tense sweep (quickstart ids, seats example, launch line, orchestra
   paragraph, quest example).
2. Apply deltas/core.md to REQ-core-2/9.
3. docs/OMLX.md opening + ready-dir example.
4. Re-pin WordingDriftTests and any text-pinning tests.
5. Full swift test; grep AC2 check.

## Risks
A pin test may reference text we missed; the grep check catches stragglers.

## Constraints consulted
TOB-1 (readable output); the roster change's REQ-core-52 wording; Grok round-2 report.
