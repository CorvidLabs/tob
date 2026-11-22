---
id: tob-vault
state: approved
type: feature
base_commit: 62840dba325f3e79e4c002b5cf4b0ced7f5ede09
---

# Tob vault

## Intent

tob vault

## Affected Canonical Specs

- `vault`
- `core`
- `pi`

## Acceptance Criteria

- tob vault (init, add, new, find, ls, index, sync, push, path) behaves as the vault delta's ADDED requirements describe, on a scratch TOB_VAULT root; tob notes and ObsidianClient are gone from Sources, help text and tests; tob --help lists vault and not notes; the people/ rule (REQ-vault-5) is enforced in code (new refuses people/, find defaults to agents/); VaultTests pass with swift test; specsync check --spec vault passes after the deltas materialize

## No-spec Rationale

Not applicable
