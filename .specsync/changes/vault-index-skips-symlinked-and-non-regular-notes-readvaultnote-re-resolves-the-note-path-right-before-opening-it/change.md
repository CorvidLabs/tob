---
id: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it
state: verifying
type: bug_fix
base_commit: 8df3e203d9c509a7e2354a6df0461ce0701816d5
---

# Vault index skips symlinked and non-regular notes; readVaultNote re-resolves the note path right before opening it (TOCTOU re-check); the hardlink policy boundary of the agents/ refusal is documented

## Intent

vault index skips symlinked and non-regular notes; readVaultNote re-resolves the note path right before opening it (TOCTOU re-check); the hardlink policy boundary of the agents/ refusal is documented

## Affected Canonical Specs

- `vault`
- `core`

## Acceptance Criteria

- 1) A planted agents/inbox/x.md symlink to ../../people/leif/n.md is skipped by tob vault index: it is not listed and agents/index.md never contains the outside note's title, while regular notes are still listed. 2) readVaultNote re-resolves the note's path and re-checks containment in the agents/ prefix immediately before opening the file (TOCTOU re-check), with a unit-level test of the re-check logic. 3) docs/VAULT.md carries a short Boundary note: the agents/ refusal is a path-level policy gate on a single-user Mac; hardlinks inside agents/ to outside files pass it by design because path checks cannot detect them. 4) Tests/TobKitTests/TobFailuresTests.swift ends with a trailing newline. 5) swift build and the full swift test suite stay green.

## No-spec Rationale

Not applicable
