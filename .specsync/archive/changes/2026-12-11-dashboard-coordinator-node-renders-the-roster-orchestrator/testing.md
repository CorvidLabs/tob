# Testing

- Full suite: 703 tests, 1 skipped, 0 failures; lint clean.
- Pin: `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode`.
- Live: the rendered page carries GLM-5.3-Flash · orchestrator and zero Claude.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dash-4 | The pin asserts the shipped-default diagram renders the roster's orchestrator label and never `>Claude<`; the live render confirms; suite 703/1/0; lint clean. |

| REQ-dashboard-3 | Pin `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode` (GLM-5.3-Flash + orchestrator render, `>Claude<` never); live page render confirms; suite 703/1/0; lint clean. |
