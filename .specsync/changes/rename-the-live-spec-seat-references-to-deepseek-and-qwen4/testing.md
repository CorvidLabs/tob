# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-2 | TobCommandTests env/guide coverage at head; orchestra names match TobKit.swift | pass |
| REQ-core-9 | TobCommandTests guide topic tests; template names match Tob.swift guide output | pass |
| REQ-core-18 | QuestTests worker vocabulary (qwen/deepseek/none free-form worker strings) | pass |
| REQ-dashboard-2 | DashboardTests.testParseScorecardKeepsTeamModelsOnly: DeepSeek row kept, others dropped (renamed from REQ-dash-2) | pass |
| REQ-dashboard-5 | DashboardTests.testModelKeyFromAgentName: w-pi-tob → deepseek, orch → glm, chk → qwen, sh → nil (renamed from REQ-dash-5) | pass |

Commands: swift test (552/1 skipped/0), specsync check.
