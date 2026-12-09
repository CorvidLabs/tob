---
change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
artifact: plan
---

# Plan

## Approach

Update Sources/TobKit/Dashboard.swift: `dashboardTeam` rows (keys glm, qwen,
bonsai; seats orchestrator · 2nd review / reviewer · checker · default ·
general agent / worker); `dashboardModelKey` gains ternary/bonsai
classification and defaults unmatched agents to the general seat (qwen) so a
future rename degrades to a real row instead of a phantom; the scorecard
filter matches GLM, Qwen, Ternary/Bonsai; the name map covers the three served
ids. Update DashboardTests accordingly.

## Out of scope

- Guide text (fixed in the guide change, archived 2026-12-08).
- Herdr template files.

## Steps

1. Edit Dashboard.swift (team, classifier, filter, map).
2. Update DashboardTests; swift test green.
3. Drive the change through verification, review, ship.

## Risks

- Unknown agent names: the classifier's fallback must be a real seat.

## Constraints consulted

- Leif's team decisions 2026-12-04/06/07 (Qwen4 swap, Flint removal,
  Ternary-Bonsai seat, Qwen3-Coder-Next removal), as recorded in the agent
  rules and the vault model-team note.
