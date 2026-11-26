# Plan

## Approach

Close the three boundary gaps Fable round-4 named on the landed q-4
vault work, each in its owner:

1. **Index (vault spec, REQ-vault-12):** `indexEntries` filters listed
   entries to regular files via `resourceValues`
   (`isSymbolicLinkKey != true && isRegularFileKey == true`); the
   planted-escaping-symlink test pins that a
   `people/`-pointing symlink under `agents/inbox/` never reaches the
   rebuilt `agents/index.md`.
2. **Read (core spec, REQ-core-28):** factor resolve-and-contain into a
   helper and run it twice — before `fileExists` (existing behaviour)
   and again immediately before the open (the TOCTOU re-check). Unit
   tests exercise the helper directly and the read across the
   dangling→materialized window.
3. **Docs (no requirement change):** a short Boundary note in
   `docs/VAULT.md` — policy gate, hardlinks pass by design,
   check-then-open not atomic; symlinked notes are not indexed.
4. **Hygiene:** trailing newline in `TobFailuresTests.swift`.

## Out of scope

- Fable item 2 (refused/missing `vault read` lines to stderr): a
  merge-time integration with q-6-5's stream separation, not this round.
- Fable item 8 option (b) (a separate hardlink requirement): option (a)
  — documentation — was chosen in the fix-round approval.
- The dangling-symlink `.missing` semantics (stays; documented).
- Fable items 7, 9, 10, 12 (q-6 or later rounds).
- `recentNotes` (returns URLs only; no content read — checked).

## Steps

T1–T6 in `tasks.md`, in order: index filter, index test, read re-check,
read tests, docs, hygiene + changelog. `swift build && swift test` green
after each code edit; real-path checks from `testing.md` after the
build; red proofs by stashing each fix and running its new test.

## Risks

- **Residual TOCTOU window** (between re-check and open): documented in
  the Boundary note; closing it fully needs O_NOFOLLOW/fstat-on-fd —
  a follow-up, not this round.
- **Behaviour change:** symlinked agent notes drop out of the index.
  Deliberate (they are the leak vector); documented; the note workflow
  creates regular files.
- **Deltas touch two landed requirements** (REQ-vault-12, REQ-core-28):
  both modifications are additive clauses on text that is stable on
  main `8df3e20`; the branch is off that base.

## Constraints consulted

- `hi/tob.md`: TOB-6 (failures loud, plain next action), TOB-9 (tests
  exercise real behaviour).
- specs/vault `REQ-vault-5` (agents never read `people/` — the boundary
  these fixes enforce consistently), `REQ-vault-12`.
- specs/core `REQ-core-28` (the typed read contract).
- PR-only rule: branch `vault-boundary-fixes`, no direct main pushes;
  the PR opens after the implementation review.
