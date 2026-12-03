# Lesson bundle: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Stranger-first surface: a tob onboard command that takes a fresh apple-silicon mac with a local model server to a working seated party in under five minutes (doctor checks, seats template, first witnessed quest, first xp row proven), plus help usage and error-hint text generated from the same source as the command definitions so documentation cannot drift from behavior (astra and fable round-5 convergence)
- **Kind**: Feature
- **Specs**: core
- **Paths**: README.md, changelog.d/2026-12-02-stranger-first-onboard.md, specs/core/core.spec.md, Sources/tob/Onboard.swift, Sources/tob/Surface.swift, Sources/tob/Tob.swift, Tests/TobKitTests/OnboardTests.swift, Tests/TobKitTests/OnboardLiveTests.swift, Tests/TobKitTests/TobHelpSurfaceTests.swift, Tests/TobKitTests/TobCommandTests.swift, docs/DEVELOPERS.md, docs/ONBOARD.md
- **Acceptance**: tob onboard on a fresh mac with omlx or another openai-compatible server completes inside five minutes and ends with a verified seated party: doctor exit 0, a seats config written, a real quest run through a real backend, a witnessed xp row in the ledger, and the chain verify passing; every help usage and error-hint string renders from the same command definitions the parser uses, with a test asserting help text matches the registered surface so the f3/f12/f13 drift class cannot recur; readme command table derives from the same source or carries a generated-at build stamp

## Evidence

- Verification commit: `3bf2dd7fbc34ce1c97e8d9f953326c07f9ece322`
- Base commit: `d54eb5a49a14c3d8d72201d3ef79a300eeb6e1f2`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

## What led here

Council round 5 (2026-11-30): both advisors, asked independently for the ONE thing
that makes tob a 9/10 for a stranger, converged here. Fable: "a tob onboard that
takes a fresh Apple Silicon Mac with local models to a working seated party in
under five minutes — today tob's intelligence is invisible without Leif's machine
state." Astra: "generate help/usage/error-hints from the same source as the parser
so docs can't drift" (three of the fourteen v0.4.0 findings — F3/F12/F13 — were
exactly this drift class). Leif approved drafting both as SpecSync changes.

## Constraints

- Onboard runs only against servers the user configures (TOB-5: no silent cloud
  default); oMLX first, any OpenAI-compatible second.
- The generated-surface work must not break the existing hand-written golden
  panel tests until they are regenerated from the same source.
- Stranger test (Leif's 9/10 plan, item 8/9) is the acceptance bar: three fresh
  agents, three clean passes.

## From the change's testing.md

# Testing

- Unit: onboard state machine (each step's success/refusal), surface-generation
  equivalence tests (help text == parsed surface).
- Real path: full onboard run against the live oMLX server in a temp HOME; timed
  under 5 minutes; ledger verify green at the end.
- Stranger test: fresh-agent pass per Leif's 9/10 plan.

## Where these lessons go

- `specs/core/context.md`
