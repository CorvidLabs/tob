---
change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
artifact: testing
---

# Testing

## Verification

1. `swift test` green including the updated DashboardTests.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-1 | swift test DashboardTests at the implementation commit 159997e (13 tests incl. testDashboardTeamNamesTheServedTeam pinning the constant + classifier cases; full suite 589/1/0 run by the orchestrator and re-run in verification); grep shows no retired member as current |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.
