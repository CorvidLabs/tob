# Lesson bundle: vault-index-title-fallback-drops-the-md-extension-not-one-character

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Vault index title fallback drops the .md extension, not one character
- **Kind**: Feature
- **Specs**: vault
- **Paths**: Sources/TobKit/Vault.swift, Tests/TobKitTests/VaultTests.swift, docs/VAULT.md, changelog.d/
- **Acceptance**: A note file without a front-matter title is listed in agents/index.md by its file name without the trailing .md extension (inbox/2026-11-25-hello-world.md indexes as 2026-11-25-hello-world), never truncated to 2026-11-25-hello-world.m; notes with a front-matter title are indexed unchanged; a new unit test covers the fallback on the real title function, and the existing VaultTests stay green.

## Evidence

- Verification commit: `6859dcc8707e2ddf9bc9aff0b27205ff3f15e51a`
- Base commit: `c439d774990d1b45c75cbc2e3f60ef5c162b0db6`
- Verified by: `specsync check --spec vault`

## From the change's context.md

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

## From the change's design.md

# Design

No design: CLI-only change. The visible effect is a corrected string in
the generated `agents/index.md`; no visuals or interactions change. The
design stage was skipped on the session for this reason.

## From the change's testing.md

# Testing

Unit tests (VaultTests, real temp files through the real function):

1. New — `testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter`:
   an untitled `My Note.md` yields the title `My Note` from `title(ofFile:)`
   (fails before the fix: it returned `My Note.m`); `note.md` yields `note`
   (was `note.m`); the extension-only name `.md` keeps its name (was `.m`);
   a front-matter `title:` still wins; and the end-to-end `indexEntries`
   list shows the untitled note under its full stem.
2. Existing — index content sections and listing stay green
   (`testIndexContentSectionsInOrderAndEmptySectionMarker`,
   `testIndexContentListsTitlesFromFrontMatter`).

Real path (TOB-9): after the build, set `TOB_VAULT` to a scratch vault,
create an untitled note under `agents/inbox/`, run the built binary's
`tob vault index`, and observe the extension-less title in the written
`agents/index.md` and the `wrote <path>` line.

Repository checks: `swift build && swift test` stays green after every code
edit (144 tests after this change). This repository's fledge config has no
`fmt` or `lint` task (`error: Unknown task`), so the suite is the check.

A Chough case for the index exists in the module's case file (TC-vault-index,
bound to `testSyncRebuildsIndexAndCommitsNewNote`); running it belongs to the
session's test stage (plain text in tasks.md, not a checkbox, so `change
check` is not blocked).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-12 (modified) | `testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter` (red before the fix: `My Note.m`; green after: `My Note`), existing index tests, real-path run of the built CLI (scratch vault, untitled `My Note.md` → index line `- [My Note](inbox/My Note.md)`) |

## Where these lessons go

- `specs/vault/context.md`
