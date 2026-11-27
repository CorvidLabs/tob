# Lesson bundle: provider-s12-wording-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Provider-s12-wording-1
- **Kind**: Feature
- **Specs**: core
- **Paths**: docs/DESIGN-provider-layer.md, specs/core/core.spec.md
- **Acceptance**: §12 wording matches §4 (seat binding → built-in omlx default; no global selection, F3) and every slice reference says §12 (core.spec.md line 68 included); zero stale §11-as-slice references (rg verified); no other section touched.

## Evidence

- Verification commit: `aad91998f5b564edec0f5ba6258e1baa2b7ec769`
- Base commit: `6baa588bd520de2429102e21adad924c72cf0f7f`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

corvid-agent's 6baa588 review of tob#50 found two stale references my §11→§12
renumber missed: the design doc's §12 still said "per §4's precedence" (§4 says
there are no per-field precedence orders) and core.spec.md:68 still cited §11
(now Handoff summary). This change fixes exactly those.

## From the change's design.md

# Design
Wording-only; no design change.

## From the change's testing.md

# Testing
rg confirms no stale "§4's precedence" and no §11-as-slice reference; specsync check green.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-10 | rg output shows zero stale references; git diff shows exactly two changed lines |

## Where these lessons go

- `specs/core/context.md`
