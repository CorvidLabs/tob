# Lesson bundle: dashboard-coordinator-node-renders-the-roster-orchestrator

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Dashboard-coordinator-node-renders-the-roster-orchestrator
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift
- **Acceptance**: The node diagram's coordinator node renders the team roster's orchestrator member (label + role), never a hardcoded Claude; a pin asserts GLM-5.3-Flash renders and >Claude< never does with the shipped default roster

## Evidence

- Verification commit: `29a5fbb3f59a6de190363b946a315496b5f697c6`
- Base commit: `0a32d917fd7f36b5ebaad0f9f89a9e51ef278007`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Leif reading the live dashboard noticed the middle node still said Claude ·
coordinator. The roster (TeamRoster, PR #104 lineage) was built for exactly
this: renders follow the team.toml file or the shipped default, which
already names GLM as orchestrator.

## From the change's testing.md

# Testing

- Full suite: 703 tests, 1 skipped, 0 failures; lint clean.
- Pin: `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode`.
- Live: the rendered page carries GLM-5.3-Flash · orchestrator and zero Claude.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dash-4 | The pin asserts the shipped-default diagram renders the roster's orchestrator label and never `>Claude<`; the live render confirms; suite 703/1/0; lint clean. |

| REQ-dashboard-3 | Pin `testNodeDiagramCoordinatorIsTheRostersOrchestratorNotAClaudeHardcode` (GLM-5.3-Flash + orchestrator render, `>Claude<` never); live page render confirms; suite 703/1/0; lint clean. |

## Where these lessons go

- `specs/dashboard/context.md`
