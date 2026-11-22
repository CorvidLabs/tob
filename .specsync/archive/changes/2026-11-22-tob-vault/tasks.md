---
change: tob-vault
artifact: tasks
---

# Tasks

- [ ] Merge `feat/tob-vault` (e5b7d9c) into `chore/vault-change` (Sources/TobKit/Vault.swift,
      Tests/TobKitTests/VaultTests.swift, the `tob vault` command tree, docs)
- [ ] Remove the `notes` subcommand, its help text, `Sources/TobKit/Obsidian.swift` and
      unused `lifeNotesVault` plumbing, plus their tests
- [ ] `tob context` per Leif's recorded answers: briefing's recent notes read the agent
      vault (`agents/`, via the vault root); `tob context search` removed; `tob env`
      shows the home Vault directory
- [ ] Update README.md, CHANGELOG.md, docs/VAULT.md, docs/MODELS.md, and the pi
      extension's static description (deltas/pi.md)
- [ ] Update specs/vault companion prose (intro, Constraints, Out of Scope) and the
      `files:` frontmatter (Obsidian.swift → Vault.swift) in the build pass
- [ ] Add `.chough/cases/vault.cases.toml` bound to the vault tests
- [ ] `swift build`, `swift test`, `specsync check --spec vault` all pass; update
      `specs/vault/vault.spec.md` files: frontmatter (Obsidian.swift → Vault.swift)
- [ ] Reviews: qwen38-reviewer, then glm53-reviewer; checker before the review gate

<!-- Completed 2026-11-22 before approval. -->