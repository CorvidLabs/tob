---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: docs
---

# Docs

- `docs/VAULT.md`, "Notes and index" bullet for `tob vault index`: make
  the fallback explicit — "falling back to the file name without its
  `.md` extension" (currently "falling back to the file name", which
  read as the raw name and left the buggy behaviour unobservable from
  the docs).
- Changelog: one `Fixed` entry under `changelog.d/` (dated, named after
  this change): the index title fallback dropped one character instead of
  the `.md` extension.
- The command's help text is unchanged.
