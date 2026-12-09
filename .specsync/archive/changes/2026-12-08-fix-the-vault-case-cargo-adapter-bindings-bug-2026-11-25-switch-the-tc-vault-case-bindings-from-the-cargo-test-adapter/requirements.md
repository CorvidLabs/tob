---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
artifact: requirements
---

# Requirements

- Every `TC-vault-*` case binding in `.chough/cases/vault.cases.toml` must
  invoke its test through the `command` adapter running
  `swift test --filter <test>`; no binding may reference the `cargo-test`
  adapter.
- At least one rewritten binding must have a real passed observation recorded
  via `chough cases run` before this change ships.
