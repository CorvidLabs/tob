---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: requirements
---

# Requirements

R1 (fallback): when a note has no front-matter `title:` (or an empty
one), its display title is the file name without the trailing `.md`
extension — `2026-11-25-hello-world.md` → `2026-11-25-hello-world`,
never `2026-11-25-hello-world.m`.

R2 (no behaviour loss): notes with a front-matter title keep indexing by
that title; non-`.md` names are unchanged; the existing VaultTests (title
extraction, index content sections) stay green.

Canonical requirement: REQ-vault-12 is modified (vault module, see
`deltas/vault.md`).
