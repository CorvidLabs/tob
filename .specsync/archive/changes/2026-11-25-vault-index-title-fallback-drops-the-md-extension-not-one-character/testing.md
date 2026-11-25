---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: testing
---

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
