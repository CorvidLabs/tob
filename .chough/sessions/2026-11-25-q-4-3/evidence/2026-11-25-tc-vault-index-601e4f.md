---
kind: evidence
id: 2026-11-25-tc-vault-index-601e4f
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
revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
content: 9d8775abd271d48a62a7626981c11fb283943fc3dabadc33bd1d45d19a287364
environment: local
fingerprint: sha256:82dbc5d2ffe95f14974aeae57b014b30d02401fdc5ed6166bddaa7d5d4cb77df
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: [specs/vault/vault.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-25T21:10:07Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 3b325caf67e5, observed 2026-11-25T21:10:07Z. The raw log stays in the machine-local store.
