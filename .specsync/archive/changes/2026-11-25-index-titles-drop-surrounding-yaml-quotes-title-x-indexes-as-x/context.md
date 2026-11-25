---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: context
---

# Context

Quest q-4 dogfood finding (subquest q-4-3). Some notes carry their
front-matter title in YAML quotes (`title: "X"`). The extractor takes
everything after `title: ` verbatim, so the index shows the note as
`"X"` — quotes and all. The index should show `X`.

What a session picking this up needs to know:

- The fix is in `frontMatterTitle(ofContents:)`
  (`Sources/TobKit/Vault.swift`, line ~185): when the trimmed value is
  surrounded by a matching pair of double or single quotes, return the
  contents without that one pair.
- This change is ordered after the q-4-2 change (native dependency
  declared): both modify REQ-vault-12, and this delta is written against
  q-4-2's rewording of the requirement. Approve and materialize q-4-2
  first.
- The sibling finding q-4-1 (vault read symlink escape) is a separate
  change and does not touch this function.
- Scope decision to confirm at the gate: the quote handling strips one
  pair of matching surrounding quotes (double or single) — the YAML
  quoted-scalar forms — and nothing else (no escaping, no other YAML
  syntax; the vault is plain markdown front matter, not a full YAML
  parser).
