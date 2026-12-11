# Testing

- Full suite: 703 tests, 1 skipped, 0 failures; lint clean.
- Pin: `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode`
  (hermetic .shippedDefault; scoped to the coord group; asserts the visible
  subtitle is the role, never the seat line, and no `>Claude<`).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-3 | The scoped hermetic pin passes; suite 703/1/0; lint clean. |
