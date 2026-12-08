---
change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
artifact: context
---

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
