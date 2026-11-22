---
change: tob-vault
artifact: research
---

# Research

- Source of truth: branch `feat/tob-vault` at e5b7d9c in the lead-named worker clone —
  read-only: `Sources/TobKit/Vault.swift` (413 lines: VaultPaths, VaultError,
  VaultIndexEntry, Vault layout/add/new/search/ls/index/sync/push),
  the CLI's main source file (the VaultCommand tree with 9 subcommands),
  `Tests/TobKitTests/VaultTests.swift` (22 tests). Reviewed by Qwen and GLM; all
  findings fixed; the lead re-ran the checks on a temp vault.
- `feat/tob-vault` still carries `tob notes` and `ObsidianClient` — the removal is
  this change's work, not the branch's.
- `ObsidianClient` consumers today: `tob notes` (retired), `tob context` briefing's
  recent-notes section, `tob context search` — hence the `tob context` question for
  Leif at the scope gate.
- Leak-guard lesson from the adoption: record keys must avoid this Mac's host-name
  word where the tool refuses them; `tob-vault` as a change id was accepted.
- Delta mechanics: `## ADDED/MODIFIED/REMOVED` with `### REQUIREMENT <id>` (and
  `### SPEC SECTION <name>` for canonical sections); frontmatter `files:` lists are
  not delta-editable, so the vault spec's file list is updated during build.

<!-- Completed 2026-11-22 before approval. -->