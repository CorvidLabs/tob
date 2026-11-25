# Delta — vault

Quest q-4 dogfood finding (subquest q-4-2). The index title fallback in
`Vault.title(ofFile:)` does `name.hasSuffix(".md") ? String(name.dropLast())
: name` — `dropLast()` removes one character, so a note file
`2026-11-25-hello-world.md` without a front-matter title is indexed as
`2026-11-25-hello-world.m`. The fallback must drop the `.md` extension.

## MODIFIED

### REQUIREMENT REQ-vault-12

`tob vault index` SHALL rebuild `agents/index.md` from the agent notes'
front-matter titles, falling back to the file name without its trailing
`.md` extension (never the file name truncated by one character), and
SHALL print `wrote <path>`.

Acceptance Criteria:

- After adding a titled note, `index` lists that note in `agents/index.md`.
- A note without a front-matter `title:` is listed by its file name
  without the `.md` extension: `inbox/2026-11-25-hello-world.md` appears
  as `2026-11-25-hello-world`, never as `2026-11-25-hello-world.m`.
- Satisfies TOB-2, TOB-8.
