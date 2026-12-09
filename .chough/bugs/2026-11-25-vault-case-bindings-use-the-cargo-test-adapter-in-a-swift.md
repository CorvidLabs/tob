---
kind: bug
id: 2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift
aliases: []
title: vault case bindings use the cargo-test adapter in a swift package
status: verified
classification: environment
scope: in-scope
impact: case-level evidence for the vault module cannot be recorded through the adapter; the bound regressions were run directly (all passing) and full-suite swift test is the project gate
criteria: []
requirements: []
cases: []
evidence:
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-init-idempotence
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-add-create-already-exists
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-add-link
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-new-refusal
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-ls-82443b
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-init-idempotence-8753a7
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-add-create-already-exists-1eeac3
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-add-link-000379
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-new-refusal-cf01f5
  - 2026-11-25-q-4-1/2026-11-25-tc-vault-ls-b31135
  - 2026-11-25-q-4-2/2026-11-25-tc-vault-index
  - 2026-11-25-q-4-2/2026-11-25-tc-vault-index-efc748
  - 2026-11-25-q-4-3/2026-11-25-tc-vault-index-592b10
  - 2026-11-25-q-4-3/2026-11-25-tc-vault-index-601e4f
  - 2026-11-25-q-4-3/2026-11-25-tc-vault-index-25f6f7
  - 2026-11-26-2026-11-25-vault-boundary-fixes/2026-11-26-tc-vault-index
  - 2026-11-26-2026-11-25-vault-boundary-fixes/2026-11-26-tc-vault-index-87b135
  - 2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/2026-12-08-tc-vault-init-idempotence
  - 2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/2026-12-08-tc-vault-init-idempotence-a69959
receipts: []
environment: local-macos-arm64
revision: 4dcd89a338950553767f8df826b32cf94db3dbee
found_by: unknown agent (hc t194) (manual report)
session: 2026-11-25-q-4-1
actor:
  - terminal: t194
related: []
created: 2026-11-25T20:34:43Z
updated: 2026-12-08T21:09:09Z
---
# vault case bindings use the cargo-test adapter in a swift package

**What happened:** chough cases run on the five TC-vault-* cases records not-run (cargo test exit 101, tests run 0)

Actual: the cargo-test adapter shells out to 'cargo test --locked --test VaultTests' but this repo is a Swift package with no Cargo.toml, so the run is recorded not-run; the bound tests must be run directly via swift test --filter

**Steps:** Trigger: chough cases run TC-vault-ls --environment local (any TC-vault-* case)

**Expected:** the case's bound Swift test runs and records a passed or failed observation

**Why it matters:** case-level evidence for the vault module cannot be recorded through the adapter; the bound regressions were run directly (all passing) and full-suite swift test is the project gate

**Fix:** All 8 TC-vault-* bindings in .chough/cases/vault.cases.toml use adapter = "command" with swift test --filter and per-test Test Case fragments; zero cargo-test references remain.

## Log

- 2026-11-25T20:34:43Z · Reported (manual report) · by unknown agent (hc t194)
- 2026-11-25T20:35:26Z · classification: unclassified -> environment; evidence: [2026-11-25-tc-vault-init-idempotence](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-init-idempotence.md), [2026-11-25-tc-vault-add-create-already-exists](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-add-create-already-exists.md), [2026-11-25-tc-vault-add-link](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-add-link.md), [2026-11-25-tc-vault-new-refusal](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-new-refusal.md), [2026-11-25-tc-vault-ls-82443b](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-ls-82443b.md). not a product defect in the q-4 changes: the bound Swift tests were run directly and pass (swift test --filter, 5/5; full suite 143/143). Does not block the q-4 sessions. · by unknown agent (hc t194)
- 2026-11-25T20:52:24Z · evidence: [2026-11-25-tc-vault-init-idempotence-8753a7](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-init-idempotence-8753a7.md), [2026-11-25-tc-vault-add-create-already-exists-1eeac3](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-add-create-already-exists-1eeac3.md), [2026-11-25-tc-vault-add-link-000379](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-add-link-000379.md), [2026-11-25-tc-vault-new-refusal-cf01f5](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-new-refusal-cf01f5.md), [2026-11-25-tc-vault-ls-b31135](../sessions/2026-11-25-q-4-1/evidence/2026-11-25-tc-vault-ls-b31135.md). rerun after the delta materialized into specs/ (runs not current); same adapter mismatch · by unknown agent (hc t194)
- 2026-11-25T21:03:30Z · evidence: [2026-11-25-tc-vault-index](../sessions/2026-11-25-q-4-2/evidence/2026-11-25-tc-vault-index.md). TC-vault-index hit the same adapter mismatch in session q-4-2; bound test run directly and passing · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:04:00Z · evidence: [2026-11-25-tc-vault-index-efc748](../sessions/2026-11-25-q-4-2/evidence/2026-11-25-tc-vault-index-efc748.md). rerun after the delta materialized into specs/ (runs not current) · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:08:55Z · evidence: [2026-11-25-tc-vault-index-592b10](../sessions/2026-11-25-q-4-3/evidence/2026-11-25-tc-vault-index-592b10.md). same adapter mismatch in session q-4-3; bound test run directly · by unknown agent (hc t194)
- 2026-11-25T21:10:07Z · evidence: [2026-11-25-tc-vault-index-601e4f](../sessions/2026-11-25-q-4-3/evidence/2026-11-25-tc-vault-index-601e4f.md). rerun after the delta materialized into specs/ (runs not current) · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:13:42Z · evidence: [2026-11-25-tc-vault-index-25f6f7](../sessions/2026-11-25-q-4-3/evidence/2026-11-25-tc-vault-index-25f6f7.md). rerun after the rebased delta materialized into specs/ (runs not current) · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:14:45Z · Evidence now in its archived session: [2026-11-25-tc-vault-init-idempotence](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-add-create-already-exists](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-add-link](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-new-refusal](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-ls-82443b](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-init-idempotence-8753a7](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-add-create-already-exists-1eeac3](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-add-link-000379](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-new-refusal-cf01f5](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-ls-b31135](../archive/sessions/2026-11-25-q-4-1.md), [2026-11-25-tc-vault-index](../archive/sessions/2026-11-25-q-4-2.md), [2026-11-25-tc-vault-index-efc748](../archive/sessions/2026-11-25-q-4-2.md), [2026-11-25-tc-vault-index-592b10](../archive/sessions/2026-11-25-q-4-3.md), [2026-11-25-tc-vault-index-601e4f](../archive/sessions/2026-11-25-q-4-3.md), [2026-11-25-tc-vault-index-25f6f7](../archive/sessions/2026-11-25-q-4-3.md) · by unknown agent (hc t194)
- 2026-11-26T03:23:51Z · evidence: [2026-11-26-tc-vault-index](../sessions/2026-11-26-2026-11-25-vault-boundary-fixes/evidence/2026-11-26-tc-vault-index.md). same adapter mismatch in the vault-boundary-fixes session; bound tests run directly · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T03:25:11Z · evidence: [2026-11-26-tc-vault-index-87b135](../sessions/2026-11-26-2026-11-25-vault-boundary-fixes/evidence/2026-11-26-tc-vault-index-87b135.md). rerun after the deltas materialized into specs/ (runs not current) · by pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-26T15:43:59Z · Evidence now in its archived session: [2026-11-26-tc-vault-index](../archive/sessions/2026-11-26-2026-11-25-vault-boundary-fixes.md), [2026-11-26-tc-vault-index-87b135](../archive/sessions/2026-11-26-2026-11-25-vault-boundary-fixes.md) · by unknown agent (hc t195)
- 2026-12-08T21:09:09Z · evidence: [2026-12-08-tc-vault-init-idempotence](../sessions/2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/evidence/2026-12-08-tc-vault-init-idempotence.md) · by unknown agent (hc t14z)
- 2026-12-08T21:09:09Z · evidence: [2026-12-08-tc-vault-init-idempotence-a69959](../sessions/2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/evidence/2026-12-08-tc-vault-init-idempotence-a69959.md) · by unknown agent (hc t14z)
- 2026-12-08T21:09:09Z · status: open -> verified; fix: All 8 TC-vault-* bindings in .chough/cases/vault.cases.toml use adapter = "command" with swift test --filter and per-test Test Case fragments; zero cargo-test references remain.. Fixed by change fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter (archived 2026-12-08): all 8 TC-vault-* bindings switched to the command adapter (swift test --filter); all 8 cases recorded real passed observations at revision c62267c. Leif approved the definition (structured interview) and the ship gate. · by unknown agent (hc t14z)
