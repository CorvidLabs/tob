---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: context
---

# Context

Quest q-4 dogfood finding (subquest q-4-2). `tob vault index` lists each
note by its front-matter `title:` or, when a note has none, by its file
name. The fallback is `String(name.dropLast())` — one character, not the
three-character `.md` extension — so an untitled note
`2026-11-25-hello-world.md` appears in `agents/index.md` as
`2026-11-25-hello-world.m`.

What a session picking this up needs to know:

- The fix is one expression in `Vault.title(ofFile:)`
  (`Sources/TobKit/Vault.swift`, line ~204): drop the `.md` suffix, not
  one character.
- The sibling finding q-4-3 (YAML-quoted titles indexing with their
  quotes) is a separate change against the same function's caller
  `frontMatterTitle`; do not fold it into this one. q-4-1 (vault read
  symlink escape) is another, separate change.
- The docs bullet for `tob vault index` ("falling back to the file
  name") is imprecise about the extension; this change makes it explicit.
