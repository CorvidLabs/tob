---
change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
artifact: context
---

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
