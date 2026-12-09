# Lesson bundle: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Re-seat the tob dashboard on the current model team: dashboardTeam rows for GLM-5.3-Flash, Qwen4-35B-A3B, Ternary-Bonsai-2.5-27B-mlx-2bit; dashboardModelKey classifies bonsai/ternary agents; name map and scorecard filter updated; DashboardTests updated. Fixes the reviewer's MINOR-5 from the guide change
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift, specs/dashboard/
- **Acceptance**: dashboardTeam lists GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and Ternary-Bonsai-2.5-27B-mlx-2bit with current seats; dashboardModelKey classifies bonsai/ternary-named agents to the bonsai seat and never returns flint; the name-shortening map covers the three served ids; swift test green

## Evidence

- Verification commit: `a5c1bd1499b152f6ba1a46dd28ea9d71ddf27c87`
- Base commit: `312f45cc6879cedcee0dddc572f6f11fbb06106b`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Sources/TobKit/Dashboard.swift still hardcodes the 2026-11-21 team:
`dashboardTeam` rows name "Qwen3.8 27B" (retired and deleted 2026-12-04) and
"Flint" (retired and deleted 2026-12-06); `dashboardModelKey` classifies every
unmatched pi agent as "flint"; the scorecard filter and the name-shortening
map cover the old ids. The seated team since 2026-12-06 is GLM-5.3-Flash-oQ4e-mtp
(orchestrator/2nd review), Qwen4-35B-A3B-oQ6e-mtp (general/reviewer/checker,
the default), Ternary-Bonsai-2.5-27B-mlx-2bit (worker; full id, the short name
404s). Found by the qwen4-reviewer's MINOR-5 during the guide change
(2026-12-08); out of that change's declared scope, so it gets its own change.

## From the change's testing.md

# Testing

## Verification

1. `swift test` green including the updated DashboardTests.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-1 | swift test DashboardTests at the implementation commit 159997e (13 tests incl. testDashboardTeamNamesTheServedTeam pinning the constant + classifier cases; full suite 589/1/0 run by the orchestrator and re-run in verification); grep shows no retired member as current |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.

## Where these lessons go

- `specs/dashboard/context.md`
