# Lesson bundle: party-selector-doc-and-spec-wording-round2

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-selector-doc-and-spec-wording-round2
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/PiSessionUsage.swift, Sources/TobKit/PartyDps.swift, specs/core/requirements.md, specs/core/history/
- **Acceptance**: Doc comments and the REQ-core-54 clause state the rule the code keeps (nearest within ±5s, else earliest later, newest-writer fallback); no 'never outrank' over-claim; history stubs carry one-line summaries

## Evidence

- Verification commit: `6856188ed5c15c7188d435714ff62baada2079d3`
- Base commit: `37528cb953bc701c32a197f836ba62cefefb4bdf`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Round-2 review of PR #123 (corvid-agent, 2026-12-11): "the docs and spec
text still describe the old rule… the spec is the requirement of record, so
it shouldn't claim 'never'."

## From the change's testing.md

# Testing

- Full suite: 694 tests, 1 skipped, 0 failures; lint clean (no behavior change).
- Text: no "closest above", no "never outrank", no smallest-at-or-after
  phrasing remains; the clause matches the three selector pins.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | All selector pins pass unchanged (behavior untouched); the clause and comments state the kept rule; suite 694/1/0; lint clean. |

## Where these lessons go

- `specs/core/context.md`
