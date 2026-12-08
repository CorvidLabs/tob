---
id: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
state: verifying
type: feature
base_commit: 769ead451250a25e087e52f88bc716de388fa7fa
---

# Fix the vault-case cargo-adapter bindings (bug 2026-11-25): switch the TC-vault-* case bindings from the cargo-test adapter, which always records not-run in this Swift package, to the command adapter running swift test --filter with expect_output fragments; verify a real passed observation and record it on the bug

## Intent

Fix the vault-case cargo-adapter bindings (bug 2026-11-25): switch the TC-vault-* case bindings from the cargo-test adapter, which always records not-run in this Swift package, to the command adapter running swift test --filter with expect_output fragments; verify a real passed observation and record it on the bug

## Affected Canonical Specs

- `vault`

## Acceptance Criteria

- Each TC-vault-* case binding in .chough/cases/vault.cases.toml runs its swift test via the command adapter (swift test --filter <test>) and a real chough cases run records a passed observation on at least one vault case; no binding references the cargo-test adapter afterward

## No-spec Rationale

Not applicable
