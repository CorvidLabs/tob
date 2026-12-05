---
change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
artifact: context
---

# Context

Three read-only verifiers swept tob 0.5.1 on 2026-12-05 (v-cmds, v-diagrams,
v-hc). Findings: the README documents `tob agent party` which does not exist
and silently renders the roster; `tob vault sync` is described as pushing
when it must never push; `tob agent status --json` only works name-first;
providers is missing from the README; the --timeout default is stated as
120 s (real: 600); ledger's ci-sync verb is missing; Qwen3.8-27B model names
are stale in README and in `tob env`'s printed roster; the onboard row
carries leaked generation metadata; rune is described inconsistently
(README :331 "still designed" vs shipped in #74; ARCHITECTURE.md draws a
Ruby shell-out that no longer exists); DESIGN-party-layer §9.3 documents a
council lead turn that contradicts the shipped advisor poll and Leif's
recorded decision; planned party nodes are drawn under "shipped". Code
corrections: the agent verb refusal list should include "party";
AgentSampler's default initialisers bypass TobKit.hcBinary. Verdicts:
v-diagrams block, v-cmds block, v-hc pass (non-blocking F1/F2 folded in).
Leif said "Yes continue" for the fixes batch.
