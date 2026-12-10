# Lesson bundle: quest-worker-wording-names-any-configured-seat

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Quest-worker-wording-names-any-configured-seat
- **Kind**: Feature
- **Specs**: core
- **Paths**: specs/core/requirements.md, Tests/TobKitTests/WordingDriftTests.swift
- **Acceptance**: The REQ-core-18 worker clause names any configured seats-config seat (or none), never a retired seat; the wording matches what the quest commands actually resolve (help text Quest.swift:85); a wording-drift test pins the clause against the shipped help vocabulary

## Evidence

- Verification commit: `c3e712d25ec498e21214fd648ccc74c19a48561a`
- Base commit: `4fe3837b3874a7dfcff45742eab61949887192a8`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Grok dogfood round 4 flagged REQ-core-18 as stale. Worker bonsai (t1sr,
2026-12-10) verified with evidence: the spec's worker clause says
"qwen, flint, or none" while the shipped surface (Sources/tob/Commands/
Quest.swift:85 help, Sources/TobKit/Quest.swift:18) says "a seats-config
seat name, e.g. qwen | bonsai | none" — any configured seat; flint is
retired. Bonsai correctly refused to hand-edit the spec (the approval must
apply the delta); this change is the delta.

## From the change's testing.md

# Testing

- WordingDriftTests gains a pin: the REQ-core-18 worker clause and the
  shipped quest help name the same seat vocabulary; "flint" appears in
  neither.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-18 | In-tree at this branch head (4fe3837b3874a7dfcff45742eab61949887192a8): the pin passes against the amended clause. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: Executed 605 tests, with 1 test skipped and 0 failures (0 unexpected) in 98.657 (98.703) seconds
- Exit code: 0
- Commit SHA at recording: 4fe3837b3874a7dfcff45742eab61949887192a8
- Lint: clean for touched files (main's pre-existing EvidenceLedger flag is fixed on PR #112).

## Where these lessons go

- `specs/core/context.md`
