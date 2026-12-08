---
id: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
state: verifying
type: feature
base_commit: 312f45cc6879cedcee0dddc572f6f11fbb06106b
---

# Re-seat the tob dashboard on the current model team: dashboardTeam rows for GLM-5.3-Flash, Qwen4-35B-A3B, Ternary-Bonsai-2.5-27B-mlx-2bit; dashboardModelKey classifies bonsai/ternary agents; name map and scorecard filter updated; DashboardTests updated. Fixes the reviewer's MINOR-5 from the guide change

## Intent

Re-seat the tob dashboard on the current model team: dashboardTeam rows for GLM-5.3-Flash, Qwen4-35B-A3B, Ternary-Bonsai-2.5-27B-mlx-2bit; dashboardModelKey classifies bonsai/ternary agents; name map and scorecard filter updated; DashboardTests updated. Fixes the reviewer's MINOR-5 from the guide change

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- dashboardTeam lists GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and Ternary-Bonsai-2.5-27B-mlx-2bit with current seats; dashboardModelKey classifies bonsai/ternary-named agents to the bonsai seat and never returns flint; the name-shortening map covers the three served ids; swift test green

## No-spec Rationale

Not applicable
