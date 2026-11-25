---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: research
---

# Research

Current code (read-only investigation):

- `Vault.title(ofFile:)` (`Sources/TobKit/Vault.swift`, line ~198):
  reads the file, tries `frontMatterTitle(ofContents:)`; on none/empty
  falls back to `name.hasSuffix(".md") ? String(name.dropLast()) :
  name`. `dropLast()` removes exactly one character — the `d` — so
  `note.md` indexes as `note.m`.
- `Vault.indexEntries(agentsDir:)` builds one `VaultIndexEntry` per
  `.md` file per agent folder, calling `title(ofFile:)`;
  `indexContent(entries:)` renders the sections. Only the fallback
  expression is wrong; the pipeline around it is fine.
- `docs/VAULT.md`'s "Notes and index" bullet says "falling back to the
  file name" — imprecise about the extension.
- The requirement text (REQ-vault-12) says the same ("falling back to
  file names"); the delta states the extension explicitly so the bug
  cannot recur under the same wording.
