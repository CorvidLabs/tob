---
change: tob-vault
artifact: testing
---

# Testing

- `swift test` — the merged `VaultTests` (22 tests) must pass; the removed
  notes/Obsidian behaviour must have no remaining tests asserting it.
- `swift build` — clean build.
- `specsync check --spec vault` (the change's verification command) — passes after the
  deltas materialize and the `files:` frontmatter is updated.
- `chough cases run` over `.chough/cases/vault.cases.toml` — cases bound to the vault
  tests and to scratch-vault QA flows (a scratch directory exported as `TOB_VAULT`):
  init idempotence, add link/create, new agent-notes-only refusal, find without/with
  `--all` (people/ exclusion), ls, index, sync (local commit only, never pushes).
- `tob --help` lists `vault` and no longer `notes` (REQ-core-1).
- Manual: `tob vault init` on a scratch root; `tob vault find 'people-only-regex'`
  exits 1 silently without `--all`.

<!-- Completed 2026-11-22 before approval. -->