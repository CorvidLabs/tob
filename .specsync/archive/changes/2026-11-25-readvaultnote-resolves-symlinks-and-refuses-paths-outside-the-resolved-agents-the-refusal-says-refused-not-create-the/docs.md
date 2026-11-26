---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: docs
---

# Docs

- `docs/VAULT.md`, "The agent rule" section: extend the
  code-enforcement paragraph — it currently names `tob vault new` and
  `tob vault find`; add that `tob vault read` resolves symlinks and
  refuses any path outside the resolved `agents/` directory, and that the
  refusal says the path was refused rather than suggesting a new note.
- Changelog: one `Fixed` entry under `changelog.d/` (dated, named after
  this change): the vault read symlink escape and the misleading
  refusal message.
- The command's help text (subcommand abstract) is unchanged.
