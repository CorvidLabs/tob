---
kind: evidence
id: 2026-11-25-tc-vault-index-efc748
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
revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
content: ecb41a23c36b0d648671fa82cb062ccb6d6d5d59634e121efae05c305dab2783
environment: local
fingerprint: sha256:82dbc5d2ffe95f14974aeae57b014b30d02401fdc5ed6166bddaa7d5d4cb77df
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: [specs/vault/vault.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-25T21:04:00Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision bc5e6e09f242, observed 2026-11-25T21:04:00Z. The raw log stays in the machine-local store.
