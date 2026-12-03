---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Design

- **Verb resolution**: the three `AgentCommandHarness.makeHarness` call sites
  in Tob.swift ask the seat's `harness` field first; a rune/rune-shell binding
  resolves `makeRuneHarness(for:)`. No seat-bound rune + Herdr absent → fall
  back to rune with a `/bin/sh -lc` session; both absent → the existing honest
  refusal, naming what is missing.
- **Timeout**: RuneHarness's wait takes a configurable seconds parameter
  (default 120, clamped to the requested value); the tob wait verb threads it.
- **Idempotent kill**: kill checks the child state first; a reaped session
  returns success (a no-op), never an error.
- **Live leg**: the live-smoke template reads TOB_LIVE_BACKEND and drives a
  rune-backed seat through the same flow when it names rune.
- **README**: a short section after the agent/herdr docs.
