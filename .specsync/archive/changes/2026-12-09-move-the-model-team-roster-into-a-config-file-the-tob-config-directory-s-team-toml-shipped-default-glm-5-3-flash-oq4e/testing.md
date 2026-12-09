---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: testing
---

# Testing

## Verification

1. `swift test` green including new TeamRoster tests and re-pinned render tests.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | swift test TeamRosterTests + guide/dashboard/onboard render tests |
| REQ-dashboard-1 | DashboardTests.testModelKeyFromAgentName + fixture-roster render tests; qwen4-reviewer round 3 pass |
| REQ-quest-1 | tob quest sub --help wording check + retired-seat grep over quest help/docs (clean); behavior unchanged |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.
