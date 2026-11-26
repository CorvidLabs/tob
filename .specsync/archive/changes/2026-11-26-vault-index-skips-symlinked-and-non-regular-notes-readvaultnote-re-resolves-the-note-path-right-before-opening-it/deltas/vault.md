# Delta — vault

Fable round-4 item 5 (on the landed q-4 vault work): `tob vault index`
bypasses the boundary the read path now enforces. `indexEntries`
(`Sources/TobKit/Vault.swift`) lists directory entries filtered only by
`pathExtension == "md"`, so a symlinked `.md` file is listed, and
`title(ofFile:)` then reads it with `String(contentsOf:)` — a planted
`agents/inbox/x.md -> ../../people/leif/n.md` gets the people-note's
front-matter title written into `agents/index.md`: content that
`tob vault read` refuses to hand over. The index SHALL list only regular
files.

## MODIFIED

### REQUIREMENT REQ-vault-12

`tob vault index` SHALL rebuild `agents/index.md` from the agent notes'
front-matter titles, falling back to the file name without its trailing
`.md` extension (never the file name truncated by one character), and
SHALL print `wrote <path>`. A front-matter title surrounded by a matching
pair of YAML quotes — `title: "X"` or `title: 'X'` — SHALL be indexed
without the surrounding quotes. The index SHALL list only regular files:
an entry under `agents/` that is a symbolic link (or otherwise not a
regular file) is skipped, and its target is never read or titled.

Acceptance Criteria:

- After adding a titled note, `index` lists that note in `agents/index.md`.
- A note without a front-matter `title:` is listed by its file name
  without the `.md` extension: `inbox/2026-11-25-hello-world.md` appears
  as `2026-11-25-hello-world`, never as `2026-11-25-hello-world.m`.
- A note whose front matter is `title: "X"` (or `title: 'X'`) is listed
  as `X`, without the quotes; an unquoted `title: X` is unchanged.
- A symlinked `.md` entry under `agents/` (e.g. `agents/inbox/x.md`
  pointing at `people/leif/n.md`) is not listed, and its target's title
  never appears in the rebuilt `agents/index.md`; regular notes are still
  listed.
- Satisfies TOB-2, TOB-8, and enforces REQ-vault-5 in code for
  `tob vault index`.
