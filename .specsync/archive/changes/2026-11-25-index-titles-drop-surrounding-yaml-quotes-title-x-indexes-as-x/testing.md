---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: testing
---

# Testing

Unit tests (VaultTests, the real `frontMatterTitle` function):

1. New — `title: "X"` → `X` (fails before the fix: returned `"X"`).
2. New — `title: 'X'` → `X`.
3. Existing — unquoted `title: My Title` → `My Title` (unchanged input,
   unchanged behaviour).
4. New — unbalanced `title: "X` → raw value, no stripping (pins the
   conservative choice).
5. Existing — the `title:` line-matching tests and the index content
   tests stay green.

Real path (TOB-9): after the build, set `TOB_VAULT` to a scratch vault,
create a note with front matter `title: "X"`, run the built binary's
`tob vault index`, and observe `X` (no quotes) in the written
`agents/index.md` and the `wrote <path>` line.

Repository checks: `swift build && swift test` stays green after every code
edit (145 tests after this change). This repository's fledge config has no
`fmt` or `lint` task (`error: Unknown task`), so the suite is the check.

Ordering: this change's test run assumes the q-4-2 change is already
merged into the working branch (declared native dependency), so the
shared requirement text composes.

A Chough case for the index exists in the module's case file (TC-vault-index,
bound to `testSyncRebuildsIndexAndCommitsNewNote`); running it belongs to the
session's test stage (plain text in tasks.md, not a checkbox, so `change
check` is not blocked).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-12 (modified) | `testFrontMatterTitleDropsSurroundingYamlQuotes` (red before: `"X"`, `'X'`, `"Quoted Note"` kept the quotes; green after), the existing `title:` line-matching and index content tests, and a real-path run of the built CLI (scratch vault, `title: "Quoted Real"` note → index line `- [Quoted Real](inbox/quoted.md)`) |
