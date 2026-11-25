---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: plan
---

# Plan

## Approach

In `frontMatterTitle(ofContents:)` (`Sources/TobKit/Vault.swift`),
after trimming the value, strip exactly one pair of matching
surrounding quotes: value starts with `"` and ends with `"` (and is at
least two characters), or starts with `'` and ends with `'` — return
the contents between them. Everything else (unquoted values,
unbalanced quotes, empty values) behaves exactly as today. The
`title:` line-matching rule is untouched.

Add tests in `Tests/TobKitTests/VaultTests.swift` calling the real
`frontMatterTitle`: `title: "X"` → `X`, `title: 'X'` → `X`,
`title: X` → `X` (unchanged), plus an unbalanced-quotes case returning
the raw value (no stripping).

## Out of scope

- Full YAML parsing, escape sequences (`\"`, `''`), multi-line titles:
  the vault is plain markdown front matter; stripping one pair of
  surrounding quotes is the whole fix.
- The `.md` fallback (q-4-2) and the vault read escape (q-4-1):
  separate changes; this one depends on q-4-2 for the shared
  requirement text only.
- Index section order, entry ordering, `wrote <path>` output.

## Steps

1. (XS) Quote-stripping in `frontMatterTitle` (a few lines, no API
   change — the return type stays `String?`).
2. (S) Tests: quoted (double, single), unquoted, unbalanced cases on
   the real function; existing VaultTests stay green.
3. (S) `swift build && swift test` green; `fledge run fmt` / `test` /
   `lint` per the repository checks.
4. (S) Real-path check: scratch vault with a `title: "X"` note, run
   the built binary's `tob vault index`, observe `X` in
   `agents/index.md` (see testing.md).
5. (S) Docs: the `docs/VAULT.md` index bullet gains the quote rule
   (applied after the q-4-2 edit to the same bullet, per the native
   dependency); one `Fixed` changelog entry under `changelog.d/`.
6. A human scope approval of this definition precedes any step (gate:
   "Scope approval of this change"); Chough cases and the human gate
   are tracked as plain text, not task checkboxes.

## Risks

- Unbalanced quotes (`title: "X`) are left raw — a deliberate
  conservative choice; the test pins it.
- The delta modifies the same requirement as q-4-2; the declared
  dependency orders the approvals, so the materialized text composes.

## Constraints consulted

- TOB-1: readable output — quote characters around a title in the
  index are exactly the glance-level noise this removes.
- TOB-9: tests call the real `frontMatterTitle`, not a copy of the
  logic.
- Starling #55 lesson: `specs/vault/requirements.md` is never
  hand-edited; the approved delta is applied by SpecSync.
