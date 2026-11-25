# Delta — vault

Quest q-4 dogfood finding (subquest q-4-3). `frontMatterTitle(ofContents:)`
returns the raw value after `title: `, so a note whose front matter is
`title: "X"` (or `title: 'X'`) is indexed with its YAML quotes — as
`"X"` — instead of as `X`. The title SHALL be the quoted scalar's
contents.

Ordered after vault-index-title-fallback-drops-the-md-extension-not-one
-character (declared dependency): this modification is written against
REQ-vault-12 as that change rewords it, so it must be approved and
materialized first. Rebased onto that change's materialized canonical text
on 2026-11-25 (the rebase changes no requirement text; the original
approval's baseline was the pre-materialization text).

## MODIFIED

### REQUIREMENT REQ-vault-12

`tob vault index` SHALL rebuild `agents/index.md` from the agent notes'
front-matter titles, falling back to the file name without its trailing
`.md` extension (never the file name truncated by one character), and
SHALL print `wrote <path>`. A front-matter title surrounded by a matching
pair of YAML quotes — `title: "X"` or `title: 'X'` — SHALL be indexed
without the surrounding quotes.

Acceptance Criteria:

- After adding a titled note, `index` lists that note in `agents/index.md`.
- A note without a front-matter `title:` is listed by its file name
  without the `.md` extension: `inbox/2026-11-25-hello-world.md` appears
  as `2026-11-25-hello-world`, never as `2026-11-25-hello-world.m`.
- A note whose front matter is `title: "X"` (or `title: 'X'`) is listed
  as `X`, without the quotes; an unquoted `title: X` is unchanged.
- Satisfies TOB-2, TOB-8.
