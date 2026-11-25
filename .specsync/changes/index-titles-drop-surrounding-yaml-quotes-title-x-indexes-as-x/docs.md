---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: docs
---

# Docs

- `docs/VAULT.md`, "Notes and index" bullet for `tob vault index`: add
  that a quoted front-matter title (`title: "X"`) is listed without its
  quotes. Applied after the q-4-2 edit to the same bullet (native
  dependency), so the two doc edits compose.
- Changelog: one `Fixed` entry under `changelog.d/` (dated, named after
  this change): YAML-quoted front-matter titles index without their
  quotes.
- The command's help text is unchanged.
