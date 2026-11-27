# Lesson bundle: provider-s12-content-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Provider-s12-content-1
- **Kind**: Feature
- **Specs**: core
- **Paths**: specs/core/core.spec.md
- **Acceptance**: specs/core/core.spec.md First implementation slice section describes the slice itself (ProviderRegistry + providers list + providers test, deferrals, URLProtocol-fake testing) — canonical spec describes current state, not edit history — with the §4-consistent wording (seat binding, no global selection).

## Evidence

- Verification commit: `809dc165af703ff4003f34756903527d9a34fca7`
- Base commit: `cc79dc2b6f296ec6cb19ab9a9332ba27971d3a93`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

corvid-agent's cc79dc2 review of tob#50: materializing provider-s12-wording-1
replaced the canonical First implementation slice section's content with the
delta's change description. A canonical spec describes the current state, not
edit history. This change restores the content (with the §4-consistent wording).

## From the change's design.md

# Design
Content restoration; no design change.

## From the change's testing.md

# Testing
Section contains the slice description (not the edit history); specsync check green.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-10 | git diff shows the section describing the slice; corvid-agent's blocker quoted the regression directly |

## Where these lessons go

- `specs/core/context.md`
