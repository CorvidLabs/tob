# Lesson bundle: vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Vault index skips symlinked and non-regular notes; readVaultNote re-resolves the note path right before opening it (TOCTOU re-check); the hardlink policy boundary of the agents/ refusal is documented
- **Kind**: BugFix
- **Specs**: vault, core
- **Paths**: Sources/TobKit/Vault.swift, Sources/TobKit/TobKit.swift, Tests/TobKitTests/VaultTests.swift, Tests/TobKitTests/TobFailuresTests.swift, docs/VAULT.md, changelog.d/
- **Acceptance**: 1) A planted agents/inbox/x.md symlink to ../../people/leif/n.md is skipped by tob vault index: it is not listed and agents/index.md never contains the outside note's title, while regular notes are still listed. 2) readVaultNote re-resolves the note's path and re-checks containment in the agents/ prefix immediately before opening the file (TOCTOU re-check), with a unit-level test of the re-check logic. 3) docs/VAULT.md carries a short Boundary note: the agents/ refusal is a path-level policy gate on a single-user Mac; hardlinks inside agents/ to outside files pass it by design because path checks cannot detect them. 4) Tests/TobKitTests/TobFailuresTests.swift ends with a trailing newline. 5) swift build and the full swift test suite stay green.

## Evidence

- Verification commit: `33682be6192ae5a92aa5324f1f891701cccb2742`
- Base commit: `8df3e203d9c509a7e2354a6df0461ce0701816d5`
- Verified by: `specsync check --spec core --spec vault`

## From the change's context.md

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

## From the change's design.md

# Design

## Index: list only regular files (Fable item 5)

`Vault.indexEntries(agentsDir:)` currently filters directory entries by
`pathExtension == "md"` only. The filter gains a regular-file check via
`URL.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])`:
an entry is indexed only when `isSymbolicLink != true` **and**
`isRegularFile == true`.

- Symlinked `.md` (dangling or not): skipped — following one could read
  a note outside `agents/`, including `people/`, which `vault read`
  refuses (REQ-vault-5). Skipping also means `title(ofFile:)` never
  opens the target.
- Other non-regular files (fifo, socket, device): skipped — reading a
  fifo would block the index; there is no reason an agent note is any of
  these.
- A missing/unreadable resource value (permissions) counts as not
  regular: skipped.
- Behavior change, deliberate and documented: a symlinked agent note no
  longer appears in the index (previously it was listed and its target
  read). The agent-notes workflow creates regular files via
  `tob vault new`; anything else is out of the note contract.

`recentNotes` was checked for the same second read path: it returns
URLs only (no content or title read), so it needs no change.

## Read: TOCTOU re-check (Fable item 4)

`TobKit.readVaultNote` resolves the note path once, checks the prefix,
then `fileExists` and opens. The resolve-and-contain step is factored
into a `static` helper (`resolvedVaultNotePath(agents:components:)` →
the resolved path, or `nil` when the resolved location escapes the
resolved `agents/` prefix, keeping the trailing-`/` boundary guard).
The read path:

1. component loop (`people` / `..`) — unchanged;
2. **first** resolve-and-contain — `.refused` on escape (unchanged
   behaviour);
3. `fileExists` — `.missing` if absent (dangling outside symlink: still
   `.missing` while its target is absent, as documented);
4. **re-resolve-and-contain (the new re-check)** — `.refused` if the
   re-resolved location now escapes: this is the window in which an
   outside target materializes between step 2 and the open;
5. open — `.missing` on read/decode failure, else `.contents`.

The re-check narrows the check-then-open window to the instant between
the re-check and the open; it does not make the sequence atomic (that
would need `O_NOFOLLOW`/fstat-on-fd). The residual is documented in the
Boundary note (below) together with the hardlink limit — both are
properties of a path-level policy gate on a single-user Mac, not an OS
boundary (Fable item 8, option (a): document, no new requirement).

The helper is `internal` (not part of the public API) so the unit tests
exercise the re-check logic directly: escaping symlink with target →
`nil`; regular note → resolved path inside `agents/`; dangling escaping
symlink → its own in-vault path (the `.missing` case); symlinked parent
folder escaping → `nil`.

## Docs: the Boundary note (Fable item 8)

A short "Boundary" section in `docs/VAULT.md` (not requirement text —
the requirement wording is unchanged apart from the two deltas above):
the `agents/` refusal is a path-level **policy gate** on a single-user
Mac, not an OS permission boundary. It catches symlink escapes (read and
index) and obvious `people`/`..` components; it cannot catch hardlinks
(path checks cannot see them), and the read's check-then-open, even with
the re-check, is not atomic. Same-user reality: the gate is about agent
discipline (agents never read `people/`), not about defending against a
malicious co-resident user.

## Hygiene (Fable item 6)

`Tests/TobKitTests/TobFailuresTests.swift` gets its trailing newline.

## From the change's testing.md

# Testing

Unit tests (real temp vault roots, real functions):

1. New — planted escaping symlink in the index (T2):
   `agents/inbox/x.md -> ../../people/leif/n.md` with a real `people/`
   note outside `agents/`; `indexEntries` skips it, the rebuilt
   `index.md` never contains the outside title, and a regular note in
   the same folder is still listed. Red before the fix: the outside
   title appears in the index.
2. New — the resolve-and-contain helper (T4, the re-check logic
   directly): escaping symlink with target → `nil` (refused); regular
   note → resolved path inside `agents/`; dangling escaping symlink →
   its own in-vault path; symlinked parent folder escaping → `nil`.
3. New — readVaultNote across the window (T4): dangling escaping
   symlink → `.missing` (documented semantics, unchanged); create the
   outside target → the next read is `.refused`, never `.contents`.
4. Existing — all q-4 read tests (present, missing, `people` path,
   symlink escapes, dangling) and the q-4 index tests stay green, same
   inputs, same behaviour.

Real path (TOB-9): after the build, set the vault-root environment
override to a scratch vault, plant `agents/inbox/x.md` →
`../../people/leif/n.md` with a titled people note, run the built CLI's
`vault index`, and observe the outside title absent from the written
`agents/index.md` while the regular notes are listed; run the built
CLI's `vault read` on the planted path and observe the refusal line
(exit 1, no contents).

Repository checks: `swift build && swift test` stays green after every
code edit. This repository's fledge config has no `fmt` or `lint` task
(`error: Unknown task`), so the suite is the check.

The TC-vault-* Chough cases (TC-vault-index bound to
`testSyncRebuildsIndexAndCommitsNewNote`) run or record in the test
stage; they currently record `not-run` through the cargo-test adapter
(open bug from the q-4 round), and their bound Swift tests are run
directly.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-12 (modified) | planted-escaping-symlink index test (red before: outside title in index; green after: skipped), existing index tests, real-path run of the built CLI (planted symlink absent from the written index) |
| REQ-core-28 (modified) | helper unit tests (escaping → refused, dangling → own path, regular → inside), readVaultNote window test (`.missing` while dangling → `.refused` once the outside target exists, never `.contents`), existing q-4 read tests unchanged |

## Where these lessons go

- `specs/vault/context.md`
- `specs/core/context.md`
