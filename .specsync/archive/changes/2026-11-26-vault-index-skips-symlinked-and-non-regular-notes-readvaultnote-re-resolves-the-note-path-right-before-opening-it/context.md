# Context

Fable's round-4 advisory review of the landed q-4 vault work (the
`vault read` symlink refusal, the `.md` fallback fix, the YAML-quote
title fix) found three boundary gaps in the vault and one file
hygiene issue. Leif approved a fix round for Fable items 5, 4, 8 and 6
(reported via the t14z dispatch, 2026-11-25); this change is that fix
round, on branch `vault-boundary-fixes` off main `8df3e20` (PR-only —
never on main).

- **Item 5 — the real hole.** `tob vault index` bypasses the refusal the
  read path enforces: `indexEntries` lists symlinked `.md` entries and
  `title(ofFile:)` reads them, so a planted
  `agents/inbox/x.md -> ../../people/leif/n.md` leaks the people-note's
  title into `agents/index.md`.
- **Item 4 — TOCTOU.** `readVaultNote` checks containment once, before
  `fileExists`; a dangling outside-pointing symlink passes that check as
  inside (it resolves to its own path) and is reported `.missing`, and if
  the outside target materializes before the open, the read follows the
  link out of `agents/`.
- **Item 8 — hardlinks.** A hardlink inside `agents/` to an outside file
  passes the path-level refusal by design (path checks cannot detect
  hardlinks). Fable's option (a): document the boundary, not a new
  requirement.
- **Item 6 — hygiene.** `Tests/TobKitTests/TobFailuresTests.swift` has no
  trailing newline (introduced by the q-4-1 commit).

What a session picking this up mid-flight needs to know:

- Fable's other items are out of scope here: item 2 (routing the
  refused/missing `vault read` lines to stderr) is a merge-time
  integration with q-6-5; item 7/9/10/12 belong to q-6 or to a later
  round. The dangling-symlink `.missing` semantics (Fable item 4, second
  paragraph) stays as-is — documented, not changed.
- Work happens only on the `vault-boundary-fixes` branch in this
  checkout; the PR is opened after the implementation review passes.
- `fledge run fmt`/`lint` do not exist in this repo; the project gate is
  `swift build` + `swift test`.
- The TC-vault-* Chough cases are bound to the `cargo-test` adapter in
  this Swift package and record `not-run` through it (bug
  2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift,
  open from the q-4 round); their bound Swift tests are run directly.
