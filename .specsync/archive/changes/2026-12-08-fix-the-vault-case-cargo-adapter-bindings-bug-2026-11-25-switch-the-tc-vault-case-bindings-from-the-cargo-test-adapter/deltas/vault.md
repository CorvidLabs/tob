---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
module: vault
---

# Delta — vault

## ADDED

### REQUIREMENT REQ-vault-15

**The vault case bindings in `.chough/cases/vault.cases.toml` SHALL invoke
their tests through chough's `command` adapter running
`swift test --filter <test>`, and SHALL NOT reference the `cargo-test`
adapter**, because tob is a Swift package and no Cargo project exists in the
repository. A binding whose `expect_output` fragment never matches its named
test SHALL be treated as a binding defect, not a test failure.

**Acceptance Criteria:**

1. Every `TC-vault-*` binding declares `adapter = "command"` with a
   `swift test --filter` invocation.
2. `grep -c 'cargo-test' .chough/cases/vault.cases.toml` returns 0.
3. At least one rewritten binding has a real passed observation recorded via
   `chough cases run`.
