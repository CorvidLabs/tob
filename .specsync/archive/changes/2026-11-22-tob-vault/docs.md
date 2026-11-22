---
change: tob-vault
artifact: docs
---

# Docs

- README.md: replace the Obsidian-vault row with `tob vault` (one vault at the home
  directory root, `agents/` git repo + `people/`); update the commands list.
- CHANGELOG.md: entry for `tob vault` (added) and `tob notes` (retired into it).
- docs/VAULT.md (new): the subcommands (init, add, new, find, ls, index, sync, push,
  path), `TOB_VAULT`, the `people/` rule with the code enforcement, and the agent
  usage guidance (`vault find '<regex>'` instead of grep through the personal vault).
- Cross-check docs that mention `tob notes` or the old personal vault path as tob's vault and
  update them to `tob vault`.

<!-- Completed 2026-11-22 before approval. -->