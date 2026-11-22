---
change: tob-vault
artifact: plan
---

# Plan

## Approach

1. Merge `feat/tob-vault` (head e5b7d9c) from the lead-named worker clone into
   `chore/vault-change` — it adds `Sources/TobKit/Vault.swift`, `Tests/TobKitTests/VaultTests.swift`
   (22 tests), the `tob vault` command tree in the CLI's main source file, and docs.
2. Remove what Leif retired: the `notes` subcommand, its help text, `Sources/TobKit/Obsidian.swift`
   and any now-unused `lifeNotesVault` plumbing in `Sources/TobKit/TobKit.swift`.
3. `tob context` and `tob env` (Leif's recorded answers): the briefing's recent-notes
   section reads the agent vault (`agents/`, via the vault root) — "Point briefing at
   agents/, drop search (Recommended)"; `tob context search` is removed (`tob vault
   find` does that job, TOB-8); `tob env` shows the one-vault root (Leif: "Show the new one-vault root
   (Recommended)"). The core delta carries both.
4. Update README.md, CHANGELOG.md, and write `docs/VAULT.md` (init, add, new, find,
   ls, index, sync, push, path; the `people/` rule; `TOB_VAULT`).
5. Add `.chough/cases/vault.cases.toml` binding cases to `VaultTests` and the
   scratch-vault QA flows; run `swift build`, `swift test`, `specsync check --spec vault`.

## Out of scope

- The exit-code fix for other commands (Leif: its own later change).
- Migrating Leif's existing personal vault into `people/leif` (he runs `tob vault add`
  himself; `tob vault` never touches his data).
- Promoting the 7 module contracts from `status: draft` (its own later change).

## Steps

1. Merge the feature branch (Flint, this checkout).
2. Remove notes/ObsidianClient and their tests/help (Flint).
3. `tob context` disposition per Leif's answer (Flint).
4. Docs and changelog (Flint).
5. Cases, full verification, review (Qwen, then GLM), review gate.

## Risks

- `tob context`'s disposition and `tob env`'s vault line are Leif's recorded answers
  (briefing → `agents/`, search dropped, env → the home Vault directory); the core delta carries them.
- The vault spec's `files:` frontmatter must switch from `Obsidian.swift` to
  `Vault.swift` when the client is removed; deltas cannot edit frontmatter, so the
  frontmatter update is part of this approved change's build work on `specs/vault/`.
- Stale companion prose in `specs/vault/requirements.md` (the intro's
  Obsidian.swift/no-`tob vault` sentence, the Constraints vault-root bullet, the
  Out-of-Scope `tob vault` bullet) cannot be delta-edited either; it is updated in the
  same build pass, and docs/MODELS.md's `tob notes` mentions (lines 72, 100) are
  updated with the docs task. The pi extension's completions adapt via
  `--experimental-dump-help`; its static description string and the
  the old notes-command test example are covered by deltas/pi.md and the declared
  extension paths.
- Merge conflicts with main.swift are likely (both branches edit it); resolve in the
  merged result's favour, keeping the removal of notes.

## Constraints consulted

- Leif's decisions of 2026-11-21 (lead relay): one vault, `tob notes` retired into it,
  agents never read or write `people/`.
- REQ-vault-5 (kept, now code-enforced) and TOB-2/6/8/9.

<!-- Completed 2026-11-22 before approval. -->