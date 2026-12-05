---
id: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
state: verifying
type: bug_fix
base_commit: f66da3ded59a86b1011b1f70cebe0b522090085b
---

# Fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams

## Intent

fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- README matches the real command surface (council party, vault sync never pushes, name-first agent status flags, providers rows, --timeout 600, ledger ci-sync, Qwen4-35B-A3B names, clean onboard row, consistent rune backend, no orphan rows). ARCHITECTURE.md diagrams show the Swift RuneHarness (no Ruby shell-out, no 'later'); stack and status table match shipped code; trailing newline restored. DESIGN-party-layer 9.3 describes the shipped advisor poll; planned nodes marked; marketplace verbs tagged as extensions; cast steps annotated. Code: tob agent <unknown-verb> refuses instead of rendering the roster; tob env prints the live roster; AgentSampler defaults resolve hc through TobKit.hcBinary. swift test 0 failures.

## No-spec Rationale

Not applicable
