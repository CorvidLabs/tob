# Delta — core

Fable round-4 item 4 (on the landed q-4 vault work): TOCTOU window in
`TobKit.readVaultNote` (`Sources/TobKit/TobKit.swift`). A dangling
outside-pointing symlink resolves to its own path (inside `agents/`), so
the first containment check passes and the note is reported `.missing`;
if the outside target materializes between `resolvingSymlinksInPath` and
the `fileExists`/open, the read follows the link to an outside file.
`readVaultNote` SHALL re-resolve the note's path and re-check containment
immediately before opening.

`Sources/TobKit/TobKit.swift` is a core-owned file (specs/core/core.spec.md
`files:`); the read contract is REQ-core-28.

## MODIFIED

### REQUIREMENT REQ-core-28

`tob vault read <path>` SHALL print an agent-vault note's contents given a
vault-relative path (a leading `agents/` is accepted, as in `tob vault
new`). `TobKit.readVaultNote` SHALL return a typed result — contents,
missing, or refused — and SHALL refuse any note whose resolved path lies
outside the resolved `agents/` directory of the vault root: a `people` or
`..` component, or a symlink (or symlinked parent folder) resolving
outside. Because the check-then-open sequence is not atomic,
`TobKit.readVaultNote` SHALL re-resolve the note's path and re-check
containment in the resolved `agents/` prefix immediately before opening
the file: a symlink whose outside target materializes between the
existence check and the open is refused, not followed. On a refused path
the command SHALL exit 1 with a plain message saying the path was refused
(agent notes only) and SHALL NOT suggest creating the note; on a missing
note it SHALL exit 1 with the create-the-note next action. Reading a
regular note inside `agents/`, with or without the leading `agents/`
component, is unchanged. Satisfies TOB-2 and TOB-6, and enforces
REQ-vault-5 in code for `tob vault read`.

Acceptance Criteria:

- A note inside `agents/` (with or without the leading `agents/`
  component) prints its contents and exits 0.
- A note that is, or sits under, a symlink resolving outside the resolved
  `agents/` directory (e.g. into `people/`) exits 1, prints a refusal
  line, prints no note contents and no create-the-note suggestion.
- A missing note inside `agents/` exits 1 with the create-the-note next
  action.
- The existing read tests (present note, missing note, `people` path) pass
  against the typed result, same inputs and same behaviour.
- The re-check logic is exercised by a unit-level test directly: the
  resolve-and-contain decision returns refused for an escaping symlink
  (target present) and the resolved in-vault path for a regular note or a
  dangling symlink (whose target is absent); an escaping symlink whose
  outside target is created after the note first reported missing is
  refused by a later read, never read as contents.
