---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
artifact: tasks
---

# Tasks

- [ ] `.chough/cases/vault.cases.toml`: all TC-vault-* bindings use the command adapter with `swift test --filter`
- [ ] `chough cases list` parses the rewritten bindings without error
- [ ] `chough cases run` records a real passed observation on at least one vault case
- [ ] No binding references the cargo-test adapter afterward
