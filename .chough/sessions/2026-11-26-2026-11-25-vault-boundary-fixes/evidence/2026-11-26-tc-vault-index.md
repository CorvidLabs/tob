---
kind: evidence
id: 2026-11-26-tc-vault-index
aliases: []
claim: "Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-vault-index]
case_digest: [6ac9ef1c607abe4aaddef037cbe8cf46b708637623854a05872c5bff3d9cd384]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - VaultTests
  - "--"
  - "--exact"
  - testSyncRebuildsIndexAndCommitsNewNote
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
environment: local
fingerprint: sha256:e053c166237e096bf7c2fbb6131b596d568641e5cb5bd4c5f45ba92c17f637cd
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: [specs/vault/vault.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-26T03:23:51Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 097ec0c7ff6c, observed 2026-11-26T03:23:51Z. The raw log stays in the machine-local store.
