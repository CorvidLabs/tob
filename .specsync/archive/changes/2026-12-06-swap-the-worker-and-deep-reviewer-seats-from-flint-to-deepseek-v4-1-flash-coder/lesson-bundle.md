# Lesson bundle: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
- **Kind**: Feature
- **Specs**: core, dashboard
- **Paths**: Sources/tob/Onboard.swift, Sources/tob/Tob.swift, Sources/tob/Commands/Harness.swift, Sources/TobKit/TobKit.swift, Sources/TobKit/Dashboard.swift, specs/core/requirements.md, docs/OMLX.md, docs/ORCHESTRATION.md, docs/DESIGN-provider-layer.md, docs/AGENTS.md, docs/MODELS.md, docs/REVIEWING.md, README.md, herdr-templates
- **Acceptance**: a fresh tob onboard writes a roster whose worker seat is deepseek (template deepseek-worker, model omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX) and whose reviewer seat resolves Qwen4; no shipped code, template or current-seat doc row directs a user to flint-worker, flint-reviewer, flint-writer or omlx/flint-oQ4e; the onboard templates still load through the strict ProviderRegistry and every roster seat resolves

## Evidence

- Verification commit: `c0d947fe2e191c7cad69dc2e854f4b964c5e522a`
- Base commit: `2f1480468f93312636786900cfff2b9fe97b993b`
- Verified by: `specsync check --spec core --spec dashboard`

## From the change's context.md

# Context

Leif's order (2026-12-06): replace and remove Flint. Both Flint builds are
unloaded and deleted from oMLX; DeepSeek V4.1 Flash Coder is loaded and proved
itself on two live worker tasks (verified by diff and tests, cross-family
review pass). The shipped seats template, help text, dashboard roster and
current-seat docs still name Flint, so a fresh `tob onboard` would write a
seat pointing at a removed model. This change moves the shipped surface to
DeepSeek and Qwen4 and retires the flint templates.

Constraints: historical and evidence records (bakeoffs, scores, review
front-matter) stay as records; the delta modifies only REQ-core-43; the quest
worker vocabulary gains deepseek (qwen stays).

## From the change's design.md

# Design

One swap, mechanical: the seatsTemplate constants (Onboard.swift) gain a
deepseek worker seat and the Qwen4 model id; every shipped example and roster
that named flint-worker, flint-reviewer or flint-oQ4e renames to the DeepSeek
equivalents; the flint template files leave both template directories. No new
abstractions; the delta only updates REQ-core-43's roster sentence and adds
the swap's acceptance criteria.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-43 | OnboardTests: templates load through the strict registry, every roster seat resolves, worker seat is deepseek; full suite green (552/1 skipped/0) | pass |
| REQ-dashboard-5 | DashboardTests.testModelKeyFromAgentName: w-pi-tob → deepseek, orch → glm, chk → qwen, sh → nil | pass |

Commands: swift test (suite), specsync check, size/complexity lint.

## Where these lessons go

- `specs/core/context.md`
- `specs/dashboard/context.md`
