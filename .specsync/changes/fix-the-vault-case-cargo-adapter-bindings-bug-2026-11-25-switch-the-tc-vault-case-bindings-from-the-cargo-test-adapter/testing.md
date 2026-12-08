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
| REQ-vault-001 | chough cases run output recorded on the bug; grep shows no cargo-test bindings |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.
