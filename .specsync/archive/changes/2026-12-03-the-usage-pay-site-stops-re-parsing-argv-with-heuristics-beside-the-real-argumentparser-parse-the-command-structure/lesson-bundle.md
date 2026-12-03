# Lesson bundle: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The usage pay site stops re-parsing argv with heuristics beside the real ArgumentParser: parse the command structure once at the entry points and pass the parsed verb and target into the pay site so boolean flags can never mis-key the work item (fable round-5 MEDIUM finding Tob.swift:126)
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/tob/Tob.swift, Tests/TobKitTests/UsageXPTests.swift
- **Acceptance**: every tob entry point that pays usage XP derives the verb and target from the parsed ArgumentParser command structure, never from argv string scanning; a boolean flag in any position can no longer change which work item a usage row keys; unit tests cover flag-before-target, flag-after-target, and boolean-flag positions for agent/image/omlx verbs; the existing 384-test suite stays green

## Evidence

- Verification commit: `94109f628bb926bd48b4452c5360a93e07fe22fe`
- Base commit: `6df2330f9198f802c766157bf9cd7a58f3985715`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

## What led here

Fable's round-5 product review (2026-11-29/30) found the usage pay site re-parses
argv with hand-rolled flag-skipping heuristics (Tob.swift:126 region) beside the real
ArgumentParser parse. A boolean flag is treated as value-taking, so a flag in the
wrong position shifts the derived work item: `tob agent --json status` and
`tob agent status --json` can key different usage rows. Leif asked for the two
council-approved 9/10 follow-ups drafted as SpecSync changes; this is the pay-site
one (his "Chough changes? Spec-sync change? Yes").

## Constraints

- The pinned REQ-core-41 semantics stay: one award per (seat, verb, target), 20-row
  daily cap, capped rows are honest 0-XP, witnessed rows win (F10, e16c3cb).
- The parse-once refactor must not change any observable pay amount for
  well-formed commands — only the mis-keying class disappears.
- Tests drive the behavior: flag-before-target, flag-after-target, boolean positions
  across agent/image/omlx verbs.

## From the change's testing.md

# Testing

- Unit: UsageXPTests flag-position matrix (T2) — red before, green after.
- Full suite: `swift test` 384+ green.
- Real path: install the debug binary, run `tob agent flint status` /
  `tob agent status --json` / `tob image list-models` with TOB_LEDGER pointed at a
  temp ledger and confirm the usage row's work item is identical regardless of
  boolean-flag position.

## Where these lessons go

- `specs/core/context.md`
