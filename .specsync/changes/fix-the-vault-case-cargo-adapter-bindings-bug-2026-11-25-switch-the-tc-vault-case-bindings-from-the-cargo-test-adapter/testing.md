---
change: fix-the-vault-case-cargo-adapter-bindings-bug-2026-11-25-switch-the-tc-vault-case-bindings-from-the-cargo-test-adapter
artifact: testing
---

# Testing

## Verification

1. `chough cases list` — bindings parse, adapters are `command`.
2. `chough cases run <vault case>` — exit 0, passed observation recorded.
3. `grep -c 'cargo-test' .chough/cases/vault.cases.toml` — 0.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-15 | chough cases run: all 8 TC-vault-* cases passed at revision c62267c (observations 2026-12-08-tc-vault-* in the session evidence folder); grep -c cargo-test on the bindings file returns 0 |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.
