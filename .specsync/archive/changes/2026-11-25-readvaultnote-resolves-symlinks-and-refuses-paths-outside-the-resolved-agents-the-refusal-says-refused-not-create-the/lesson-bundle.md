# Lesson bundle: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: ReadVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'
- **Kind**: Feature
- **Specs**: vault, core
- **Paths**: Sources/TobKit/TobKit.swift, <redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift, Tests/TobKitTests/TobFailuresTests.swift, docs/VAULT.md, changelog.d/
- **Acceptance**: tob vault read still reads a note inside the resolved agents/ (with or without the leading agents/ component); a note whose resolved path escapes the resolved agents/ directory (symlink, or symlinked parent, pointing outside, including people/) is refused: exit 1 with a message saying the path was refused, never the create-the-note hint; a missing note inside agents/ still exits 1 with the create-the-note next action; the existing tests (present note, missing note, people path) pass against the new API; a new test builds a temp vault with a symlink escaping agents/ and asserts refusal.

## Evidence

- Verification commit: `b996985e45db59fb85fadd2a22cbd3a5095ae101`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec core --spec vault`

## From the change's context.md

# Context

Quest q-4 dogfood finding (subquest q-4-1). `tob vault read` calls
`TobKit.readVaultNote`, which guards only the literal path components: a
`people` or `..` component refuses, everything else is joined onto
`agents/` and read. It never resolves symlinks. A note file that is a
symlink (or a note under a symlinked folder) can therefore point outside
the resolved `agents/` directory — including into `people/` — and the
contents would be printed, bypassing REQ-vault-5 (agents never read
`people/`).

Second half of the finding: the vault read handler has one failure path.
Whether the path was refused or the note is simply missing, it builds a
`TobFailure` whose next action is "run 'tob vault new ...' to create the
note". A refusal that suggests creating the note is a misdirected next
action (TOB-6: the message says what to do next).

What a session picking this up needs to know:

- The fix is scoped by the quest to `readVaultNote` (shared kit) plus the
  vault read handler's message. The index-title findings (q-4-2, q-4-3)
  touch the vault index module in separate changes and are out of scope
  here.
- The `people`/`..` component check stays; the symlink containment check is
  added on top of it, and the read result must distinguish refused from
  missing so the handler can choose the message.
- The command source path must be stored redacted in the native records
  because the leak guard treats this machine's host name (which the command
  source's path contains) as a leak. Precedent and ruling: the seats-harness
  change's record note (Leif, pi chat t14z, 2026-11-25 — allow the tool
  name as a special case, handled in the change records, not in chough).

## From the change's design.md

# Design

No design: CLI-only change. No visuals or interactions change; the only
user-visible surface is a refusal message on a path that is already
rejected today via `people`/`..`. The design stage was skipped on the
session for this reason.

## From the change's testing.md

# Testing

Unit tests (TobFailuresTests, real temp filesystem, real symlinks):

1. Present note: `agents/inbox/<note>.md` and `inbox/<note>.md` both
   return the contents (old inputs, old behaviour — the test must still
   pass for the old input).
2. Missing note inside `agents/`: `missing` result.
3. `people/` component: `refused` (was nil before; same behaviour, typed
   now).
4. New — escaping symlink: a note path inside `agents/inbox/` that is a
   symlink to a file outside the vault root (e.g. under `people/`):
   `refused`, and the target's contents are never read.
5. New — symlinked parent folder: `agents/inbox` itself a symlink out of
   the root: `refused`.
6. Dangling symlink (target absent): resolves to its own path, so it
   reports `missing` while the target is absent (nothing is readable);
   once the outside target exists, the same path reports `refused`
   (the refusal tracks the target).

Real path (TOB-9): after the build, set `TOB_VAULT` to a scratch vault,
create an escaping symlink under `agents/inbox/`, run the built binary's
vault read subcommand, and observe: exit 1, a refusal line (contains
"refused"), no note contents, no create-the-note hint; then run the same
subcommand on a missing note and observe the create-the-note next action
still there.

Repository checks: `fledge run fmt`, `fledge run test`, `fledge run lint`
must pass; `swift build && swift test` stays green after every code edit.

A Chough case for the refusal exists in the module's case file; running or
recording it belongs to the session's test stage (plain text in tasks.md,
not a checkbox, so `change check` is not blocked).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-vault-5 (modified) | `Tests/TobKitTests/TobFailuresTests.swift`: `testReadVaultNoteRefusesSymlinkEscapingToPeople`, `testReadVaultNoteRefusesSymlinkedParentFolder`, `testReadVaultNoteRefusesDanglingOutsideSymlinkAndMissesDanglingInside`, `testReadVaultNoteRefusesPeoplePaths` (real temp vaults, real symlinks); real-path run of the built `tob vault read` against a scratch `TOB_VAULT` (refusal line, exit 1) |
| REQ-core-28 (added) | `Tests/TobKitTests/TobFailuresTests.swift`: the three existing read tests adapted to the typed result (present/missing/people inputs unchanged) plus `testRefusedNoteFailureSaysRefusedAndNeverSuggestsCreate`; real-path run of the built binary: contents for a regular note, refusal for the escaping symlink, create-the-note next action kept for a missing note |

## Where these lessons go

- `specs/vault/context.md`
- `specs/core/context.md`
