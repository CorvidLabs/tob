---
kind: session
id: 2026-12-05-sweep-fixes
aliases: [sweep-fixes]
objective: "Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback"
intent_scope: ""
modules: []
stage: accept
stage_status: active
iteration: 1
callers: []
native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
pr: ""
criteria: [TOB-1, TOB-6]
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-12-05-sweep-fixes-swift-test-520-0-2-new-tests-lint-clean-tob-agent
  - 2026-12-05-tc-core-agent-panel-appendix
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback

## Goal

Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback

## Where it stands

## Decisions and why

## What was verified

- [sweep fixes: swift test 520/0 (2 new tests); lint clean; tob agent party/council refuse exit 1; tob env prints Qwen4-35B-A3B roster; AgentSampler defaults via hcBinary; README/ARCHITECTURE/harness-layer/party-layer updated to shipped reality](evidence/2026-12-05-sweep-fixes-swift-test-520-0-2-new-tests-lint-clean-tob-agent.md)
- [Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0).](evidence/2026-12-05-tc-core-agent-panel-appendix.md)

## Open threads

## Timeline

- 2026-12-05T15:13:46Z · start · intent → intent · Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback ^t-ca7a91
  - revision: f66da3ded59a86b1011b1f70cebe0b522090085b
  - by: unknown agent (hc t14z)
- 2026-12-05T15:14:04Z · skip · intent → design · documentation accuracy fixes and small refusal/model-name corrections; no visual surface beyond the existing CLI text ^t-d2f33f
  - revision: f66da3ded59a86b1011b1f70cebe0b522090085b
  - by: unknown agent (hc t14z)
- 2026-12-05T15:14:09Z · skip · design → plan · documentation accuracy fixes and small refusal/model-name corrections; no visual surface beyond the existing CLI text ^t-fd68a5
  - revision: f66da3ded59a86b1011b1f70cebe0b522090085b
  - by: unknown agent (hc t14z)
- 2026-12-05T15:16:18Z · advance · plan → build · native:verifying ^t-917f45
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - gate: native:verifying
  - revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
  - by: unknown agent (hc t14z)
- 2026-12-05T15:22:42Z · advance · build → test · native:verifying ^t-959021
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - gate: native:verifying
  - revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
  - by: unknown agent (hc t14z)
- 2026-12-05T15:22:57Z · advance · test → accept · native:verifying ^t-034118
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - gate: native:verifying
  - revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
  - by: unknown agent (hc t14z)
