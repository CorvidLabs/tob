---
kind: evidence
id: 2026-11-25-tc-vault-add-create-already-exists-1eeac3
aliases: []
claim: "Ran cargo test --locked --test VaultTests -- --exact testAddCreatesNewPeopleFolderWithStub for TC-vault-add-create-already-exists: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-vault-add-create-already-exists]
case_digest: [e2c6784c2f89f7018ed322361c11ee806cc98ea34c69b73d12e0a37175d90354]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - VaultTests
  - "--"
  - "--exact"
  - testAddCreatesNewPeopleFolderWithStub
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 4dcd89a338950553767f8df826b32cf94db3dbee
content: d7f860513846d6836f5bea010f015c6ec62f8694440b5e04056b333a2fa82cbc
environment: local
fingerprint: sha256:82dbc5d2ffe95f14974aeae57b014b30d02401fdc5ed6166bddaa7d5d4cb77df
criteria: [TOB-2, TOB-6]
requirements: [REQ-vault-8]
contracts: [specs/vault/vault.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-25T20:52:03Z
actor:
  - terminal: t194
---
**Ran cargo test --locked --test VaultTests -- --exact testAddCreatesNewPeopleFolderWithStub for TC-vault-add-create-already-exists: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 4dcd89a33895, observed 2026-11-25T20:52:03Z. The raw log stays in the machine-local store.
