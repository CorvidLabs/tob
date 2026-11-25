# Changelog — q-4-1: vault read symlink escape + refusal message

- **Fixed**: `tob vault read` no longer follows symlinks outside the vault:
  `readVaultNote` now resolves the requested path and the `agents/` directory
  with symlinks followed, and refuses any path whose resolved location lies
  outside the resolved `agents/` directory (a `people`/`..` component, or a
  symlinked note or folder pointing outside) — previously a symlink inside
  `agents/` could read a file that resolves outside, including `people/`
  (REQ-vault-5). The read result is now typed (contents / missing / refused).
- **Fixed**: a refused `tob vault read` path now exits 1 with a line that
  says the path was refused (agent notes only); it no longer suggests running
  `tob vault new` to create the note. A missing note keeps the
  create-the-note next action.
