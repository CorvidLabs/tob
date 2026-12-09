---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: plan
---

# Plan

## Approach

1. New TobKit type `TeamRoster` (Codable TOML rows: key, label, modelID,
   seat, template, role) + loader resolving the tob config directory's
   team.toml; a static DEFAULT constant carries the current team (the
   guide change's team) so a missing file renders correctly.
2. `orchestraSummary`, `dashboardTeam` consumers, and onboard's
   seatsTemplate render from the loaded roster (onboard writes the default
   file when creating seats).
3. Sweep the stragglers: Character, Quest, Harness, AgentCommandHarness
   examples and MODELS.md front matter stop naming retired seats as current.
4. Tests: loader round-trip + missing-file default + unseated-model
   degradation; guide/dashboard/onboard render tests re-pinned to the file.

## Out of scope

- The vault/herdr/chough integrations; the omlx status surface.
- CI runner questions (PR #104 base note).

## Steps

Implement, test green, then the standard verify → review → ship gates.

## Risks

- Dashboard render paths index by team key; the loader must preserve keys
  glm/qwen/bonsai or the scorecard filter degrades (covered by tests).

## Constraints consulted

- TOB-5 (local-only); REQ-core-43 (onboard seats template); the guide
  change's REQ (REQ-core-52) and dashboard REQ-dashboard-1 — both re-pointed
  at the file by this change's deltas.
