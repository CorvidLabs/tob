---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: testing
---

# Testing

Unit tests (VaultTests, real temp files through the real function):

1. New — fallback: an untitled note file
   `2026-11-25-hello-world.md` yields the title
   `2026-11-25-hello-world` from `title(ofFile:)` (fails before the fix:
   it returned `2026-11-25-hello-world.m`).
2. Existing — a note with a front-matter `title:` yields that title
   (unchanged input, unchanged behaviour).
3. Existing — index content sections and listing stay green
   (`testIndexContentSectionsInOrderAndEmptySectionMarker`,
   `testIndexContentListsTitlesFromFrontMatter`).

Real path (TOB-9): after the build, set `TOB_VAULT` to a scratch vault,
create an untitled note under `agents/inbox/`, run the built binary's
`tob vault index`, and observe the extension-less title in the written
`agents/index.md` and the `wrote <path>` line.

Repository checks: `fledge run fmt`, `fledge run test`, `fledge run lint`
must pass; `swift build && swift test` stays green after every code edit.

A Chough case for the index exists in the module's case file; running or
recording it belongs to the session's test stage (plain text in tasks.md,
not a checkbox, so `change check` is not blocked).
