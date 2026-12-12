# Lesson bundle: dashboard-coordinator-node-round4-render-and-pin-fixes

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Dashboard-coordinator-node-round4-render-and-pin-fixes
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift, specs/dashboard/requirements.md
- **Acceptance**: The coordinator node's visible subtitle is the role (orchestrator) with label + seat in the tooltip, never a doubled seat line; the pin is hermetic (shippedDefault roster) and scoped to the coord group; REQ-dash-4's diagram bullet no longer names Claude

## Evidence

- Verification commit: `cedcac5574ef6bb56d52656aacff3537c7ab76dd`
- Base commit: `f82b9f67db34ca8bf278557c9837f5433242b30c`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Round-4 review of PR #122 (corvid-agent, 2026-12-11). The doubled seat line
would also have overflowed the 116px box into the oMLX node.

## From the change's testing.md

# Testing

- Full suite: 703 tests, 1 skipped, 0 failures; lint clean.
- Pin: `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode`
  (hermetic .shippedDefault; scoped to the coord group; asserts the visible
  subtitle is the role, never the seat line, and no `>Claude<`).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-3 | The scoped hermetic pin passes; suite 703/1/0; lint clean. |

## Where these lessons go

- `specs/dashboard/context.md`
