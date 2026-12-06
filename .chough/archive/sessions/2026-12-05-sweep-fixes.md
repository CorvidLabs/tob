---
kind: session
id: 2026-12-05-sweep-fixes
aliases: [sweep-fixes]
objective: "Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback"
stage: done
stage_status: archived
iteration: 1
native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
criteria: [TOB-1, TOB-6]
observations:
  - 2026-12-05-sweep-fixes-swift-test-520-0-2-new-tests-lint-clean-tob-agent
  - 2026-12-05-tc-core-agent-panel-appendix
  - 2026-12-05-checker-round-2-fixes-bare-tob-agent-status-keeps-working-exit
  - 2026-12-05-review-round-3-fixes-strict-refusal-test-exitcode-1-asserted
closed: 2026-12-05
outcome: done
---
# Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback

## Goal

Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback

## Where it stands

## Decisions and why

- leif decided "sweep fixes ready for review: docs match the shipped surface; tob agent verb-led forms refuse; env roster refreshed; 520/0": "all of it now fan out" (pi chat (pi harness session t14z), 2026-12-05 ~09:00 UTC, directing the sweep-fixes batch (scope pre-approved: 'Approve scope + TobKit.swift (Recommended)')); recorded by pi-t14z; a relayed claim, not authenticated; ran specsync change review fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams as 0xLeif with verdict pass

## What was verified

- sweep fixes: swift test 520/0 (2 new tests); lint clean; tob agent party/council refuse exit 1; tob env prints Qwen4-35B-A3B roster; AgentSampler defaults via hcBinary; README/ARCHITECTURE/harness-layer/party-layer updated to shipped reality ^2026-12-05-sweep-fixes-swift-test-520-0-2-new-tests-lint-clean-tob-agent
- Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0). - 8c33bfdb54ca; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-05-tc-core-agent-panel-appendix
- checker round 2 fixes: bare tob agent status keeps working (exit 0, roster renders); refusal list = send/stop/do/party; 520/0 at the delivered tree; scope now declares Sources/TobKit/TobKit.swift (Leif: 'Approve scope + TobKit.swift (Recommended)'); gitignored session runtime files untracked again; council-party dead-path claims removed; context line back to the recorded 256K team windows ^2026-12-05-checker-round-2-fixes-bare-tob-agent-status-keeps-working-exit
- review round 3 fixes: strict refusal test (ExitCode(1) asserted; only party/council reach Agent.run) + positive bare-status roster guard; AgentCouncil dropped from Agent's subcommands (dead code), council refusal points at tob council party; PartyDps test asserts equality with the canonical hcBinary resolver; 521/0 at this tree ^2026-12-05-review-round-3-fixes-strict-refusal-test-exitcode-1-asserted

## Bugs

None.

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
- 2026-12-05T15:23:36Z · gate-opened · accept → accept · sweep fixes ready for review: docs match the shipped surface; tob agent verb-led forms refuse; env roster refreshed; 520/0 ^t-145a33
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - revision: dddaea7e19d62857ae24475f990de17410431ca1
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14z)
- 2026-12-05T15:55:03Z · direct-native-write · accept → accept · fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-8c9e4f
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - revision: 5cc6ab55f76c16310756c59a8fdca22ca8289e37
  - direct_write:
    - change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-05T15:55:03Z · gate-closed · accept → accept · sweep fixes ready for review: docs match the shipped surface; tob agent verb-led forms refuse; env roster refreshed; 520/0 ^t-64a280
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - revision: 5cc6ab55f76c16310756c59a8fdca22ca8289e37
  - relayed_by:
    - decided_by: leif
    - words: all of it now fan out
    - where: pi chat (pi harness session t14z), 2026-12-05 ~09:00 UTC, directing the sweep-fixes batch (scope pre-approved: 'Approve scope + TobKit.swift (Recommended)')
    - recorded_by: pi-t14z
    - summary_digest: eb0f6fbc78daec78a4caf095df1073771ef2ee432c38f3df383abe5c0d2c4ba6
    - list: 1e1bcd115f6d
    - native: specsync change review fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
    - actor: 0xLeif
  - by: unknown agent (hc t14z)
- 2026-12-05T15:55:04Z · advance · accept → done · native:archived ^t-5c4113
  - native_change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
  - gate: native:archived
  - revision: 5cc6ab55f76c16310756c59a8fdca22ca8289e37
  - by: unknown agent (hc t14z)

Closed 2026-12-05: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-05-sweep-fixes-swift-test-520-0-2-new-tests-lint-clean-tob-agent
    claim: "sweep fixes: swift test 520/0 (2 new tests); lint clean; tob agent party/council refuse exit 1; tob env prints Qwen4-35B-A3B roster; AgentSampler defaults via hcBinary; README/ARCHITECTURE/harness-layer/party-layer updated to shipped reality"
    result: passed
    revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
    environment: local
    content: 43386c36a40106ada44337756c3472f42d170136b6358e8a0b11ea8de19e4a88
    criteria: TOB-1
    requirements: REQ-core-2
    observed: 2026-12-05T15:22:40Z
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-tc-core-agent-panel-appendix
    claim: "Ran swift test --filter CharacterTests for TC-core-agent-panel-appendix: passed (exit 0)."
    result: passed
    command: swift test --filter CharacterTests
    revision: a53a92f6e8581ee9027df9e8ec72dae6856a1d22
    environment: local
    content: 43386c36a40106ada44337756c3472f42d170136b6358e8a0b11ea8de19e4a88
    fingerprint: sha256:8c33bfdb54caf39c2f9cdd0c74aca05a72e8d6c16c0568f23cc55183381267f4
    case: TC-core-agent-panel-appendix
    case_digest: f7be9626f9ff1bc930aaaee1d0ac8c4cac42fa3b7acb394938834ba8746b5267
    criteria: TOB-9
    requirements: REQ-core-26
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-05T15:22:52Z
    duration_seconds: 2
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-checker-round-2-fixes-bare-tob-agent-status-keeps-working-exit
    claim: "checker round 2 fixes: bare tob agent status keeps working (exit 0, roster renders); refusal list = send/stop/do/party; 520/0 at the delivered tree; scope now declares Sources/TobKit/TobKit.swift (Leif: 'Approve scope + TobKit.swift (Recommended)'); gitignored session runtime files untracked again; council-party dead-path claims removed; context line back to the recorded 256K team windows"
    result: passed
    revision: dddaea7e19d62857ae24475f990de17410431ca1
    environment: local
    content: 4dc8ef5c5f1843dbd101e26d38d1d3b68c0b190bce2f29c0c7b6f13bbd813f40
    criteria: TOB-6
    requirements: REQ-core-2
    observed: 2026-12-05T15:37:09Z
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-review-round-3-fixes-strict-refusal-test-exitcode-1-asserted
    claim: "review round 3 fixes: strict refusal test (ExitCode(1) asserted; only party/council reach Agent.run) + positive bare-status roster guard; AgentCouncil dropped from Agent's subcommands (dead code), council refusal points at tob council party; PartyDps test asserts equality with the canonical hcBinary resolver; 521/0 at this tree"
    result: passed
    revision: b072499160e3293f5700ef7dd540653c60ad696f
    environment: local
    content: 95ba441df245fa2c85ba509d65606f77ed655af32da252c45d1befb4e8ad9c74
    criteria: TOB-6
    requirements: REQ-core-2
    observed: 2026-12-05T15:54:24Z
    actor: unknown agent (hc t14z)
```
