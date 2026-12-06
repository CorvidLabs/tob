# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-43 | OnboardTests: templates load through the strict registry, every roster seat resolves, worker seat is deepseek; full suite green (552/1 skipped/0) | pass |
| REQ-dashboard-5 | DashboardTests.testModelKeyFromAgentName: w-pi-tob → deepseek, orch → glm, chk → qwen, sh → nil | pass |

Commands: swift test (suite), specsync check, size/complexity lint.
