---
change: vault-index-title-fallback-drops-the-md-extension-not-one-character
artifact: plan
---

# Plan

## Approach

In `Vault.title(ofFile:)` (`Sources/TobKit/Vault.swift`), replace the
fallback `name.hasSuffix(".md") ? String(name.dropLast()) : name` with a
suffix drop of the whole `.md` extension (e.g. `String(name.dropLast(3))`
or a `hasSuffix`/`replacingOccurrences`-free trim of the suffix). The
function keeps its shape: front-matter title first, file-name fallback
second, existing empty-guard behaviour intact. Add a test that exercises
`title(ofFile:)` (the real function) with a temp untitled note file
`2026-11-25-hello-world.md` and asserts the fallback is
`2026-11-25-hello-world`.

## Out of scope

- q-4-3: YAML-quoted front-matter titles (`title: "X"` indexing as
  `X`) — separate change against `frontMatterTitle`.
- q-4-1: the vault read symlink escape — separate change.
- The index's section order, ordering of entries, and `wrote <path>`
  output: unchanged.
- No spec change beyond REQ-vault-12's fallback wording.

## Steps

1. (XS) Fix the fallback expression in `title(ofFile:)`.
2. (S) Test: new fallback test in `Tests/TobKitTests/VaultTests.swift`
   (real temp file through the real function); confirm the existing
   title/index tests still pass.
3. (S) `swift build && swift test` green; `fledge run fmt` / `test` /
   `lint` per the repository checks.
4. (S) Real-path check: point `TOB_VAULT` at a scratch vault with an
   untitled note, run the built binary's `tob vault index`, and observe
   the extension-less title in `agents/index.md` (see testing.md).
5. (S) Docs: make the `docs/VAULT.md` index bullet explicit about the
   extension; one `Fixed` changelog entry under `changelog.d/`.
6. A human scope approval of this definition precedes any step (gate:
   "Scope approval of this change"); Chough cases and the human gate are
   tracked as plain text, not task checkboxes.

## Risks

- None material: a single expression with a unit test on the real
  function. The only judgement call is that "file name" in the old
  requirement text meant "base name with extension", which the new
  wording states explicitly.

## Constraints consulted

- TOB-1: readable, correct output — a truncated title
  (`…world.m`) is exactly the kind of glance-read breakage this fixes.
- TOB-9: the test calls the real `title(ofFile:)` on a real temp file,
  not a copy of the logic.
- Starling #55 lesson: `specs/vault/requirements.md` is never
  hand-edited; the approved delta is applied by SpecSync.
