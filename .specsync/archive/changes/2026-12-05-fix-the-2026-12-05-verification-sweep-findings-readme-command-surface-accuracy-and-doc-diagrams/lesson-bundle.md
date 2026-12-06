# Lesson bundle: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
- **Kind**: BugFix
- **Specs**: core
- **Paths**: README.md, docs/ARCHITECTURE.md, docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md, docs/COUNCIL-FINDINGS.md, Sources/tob/Commands/Agent.swift, Sources/tob/Tob.swift, Sources/TobKit/PartyDps.swift, Tests/TobKitTests, Sources/TobKit/TobKit.swift
- **Acceptance**: README matches the real command surface (council party, vault sync never pushes, name-first agent status flags, providers rows, --timeout 600, ledger ci-sync, Qwen4-35B-A3B names, clean onboard row, consistent rune backend, no orphan rows). ARCHITECTURE.md diagrams show the Swift RuneHarness (no Ruby shell-out, no 'later'); stack and status table match shipped code; trailing newline restored. DESIGN-party-layer 9.3 describes the shipped advisor poll; planned nodes marked; marketplace verbs tagged as extensions; cast steps annotated. Code: tob agent <unknown-verb> refuses instead of rendering the roster; tob env prints the live roster; AgentSampler defaults resolve hc through TobKit.hcBinary. swift test 0 failures.

## Evidence

- Verification commit: `783d0d73d25996be8120b60d3b2805445381827a`
- Base commit: `f66da3ded59a86b1011b1f70cebe0b522090085b`
- Verified by: `specsync check --spec core`

## From the change's context.md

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

## From the change's design.md

# Design

No design surface beyond the delta: docs edits restore descriptions to what
the code already does; code edits are a refusal-list entry (Agent.run's
unknown-verb handling), a printed-roster refresh in the env guide (the
REQ-core-2 delta), and default-initialiser resolution through the existing
TobKit.hcBinary helper. No new modules, no protocol changes, no persisted
data.

## From the change's testing.md

# Testing

- `swift test` full suite — 0 failures (new tests: agent unknown-verb refusal
  includes party; AgentSampler default resolves hcBinary).
- `specsync check` — consistent with the committed tree.
- Doc claims verified against the binary: `tob council party --help`,
  `tob vault sync --help`, `tob agent <seat> status --json` exit 0,
  `tob providers list`, `tob ledger --help`, `tob env`.

## Where these lessons go

- `specs/core/context.md`
