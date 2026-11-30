---
change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
artifact: plan
---

# Plan

## Approach

Two pieces, one change. `tob onboard` (Sources/tob/Onboard.swift) is a state
machine: doctor checks (server reachable, model listed, binaries found), a
seats-config write (interactive approval or --yes defaults), one real quest
driven through the real backend, the first witnessed XP row, `tob ledger
verify`, and a printed summary naming every artifact. The generated surface
(Sources/TobKit + Tob.swift) renders help, usage strings and error hints from
the registered ArgumentParser command tree, with the README command table
derived or stamped, so the documented surface cannot drift from behavior
(F3/F12/F13 class). Server choice comes only from user configuration (TOB-5).

## Out of scope

- Cloud provider onboarding defaults (TOB-5 forbids silent cloud).
- Regenerating hand-written design docs beyond the README command table.
- The rook/arena spectator feed (q-9 owns it).
- Any XP-award changes (REQ-core-41/42 unchanged).

## Steps

1. Onboard state machine + per-step refusals (R2), unit tests for success and
   every named failure.
2. Surface generation from command definitions + equivalence tests; regenerate
   golden panels from the same source.
3. Wire `tob onboard` into the CLI; docs/ONBOARD.md walkthrough.
4. Real-path timed run in a temp HOME against the live oMLX server.

## Risks

- Golden panel churn: regenerating help from the parser may shift existing
  golden tests — fixtures update only where the format itself changed, noted
  in the commit.
- Onboard depends on a live model server; tests must use recorded fixtures,
  never a live server in CI.
- The 5-minute budget fails on slow first model load — the summary reports
  timing honestly rather than failing the run.

## Constraints consulted

- Leif's approval 2026-11-30 ("I approve both of those") for this definition.
- TOB-1/TOB-2 (readable output, stable non-interactive behavior), TOB-5
  (local first, no silent cloud), TOB-6 (plain failures).
- Leif's 9/10 plan items 5 and 8 (setup + agent experience; stranger test).
- Council round-5 convergence: fable (onboard <5 min), astra (generated
  surface).
