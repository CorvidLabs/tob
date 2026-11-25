---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: requirements
---

# Requirements

R1 (quote stripping): when the front-matter `title:` value is
surrounded by a matching pair of YAML quotes — `title: "X"` or
`title: 'X'` — the display title is `X`, without the quotes. Only one
pair of surrounding quotes is stripped; the value's contents are
otherwise unchanged (no unescaping, no other YAML parsing).

R2 (no behaviour loss): an unquoted `title: X` still yields `X`; the
`title:` line-matching rule (only a line starting with `title: `
counts) is unchanged; existing VaultTests stay green.

R3 (ordering): this change depends on
vault-index-title-fallback-drops-the-md-extension-not-one-character
(declared natively); its delta is written against that change's
rewording of REQ-vault-12.

Canonical requirement: REQ-vault-12 is modified (vault module, see
`deltas/vault.md`).
