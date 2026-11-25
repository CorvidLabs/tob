# Delta — core

`Sources/TobKit/TobKit.swift` and the command source are core-owned files
(specs/core/core.spec.md `files:`). This change moves `readVaultNote` to a
typed result and changes the vault read handler's failure message. The
command-level contract of `tob vault read` is new spec coverage (it has no
requirement today); the people/ protection it enforces stays the vault
contract (REQ-vault-5, see the vault delta). Numbering: REQ-core-24/25 are
taken by the seats-harness change, REQ-core-26/27 by the character panel
change (per the orchestrator's dispatch; on this base the spec tops out at
REQ-core-23), so this adds REQ-core-28.

## Added

### REQUIREMENT REQ-core-28

`tob vault read <path>` SHALL print an agent-vault note's contents given a
vault-relative path (a leading `agents/` is accepted, as in `tob vault
new`). `TobKit.readVaultNote` SHALL return a typed result — contents,
missing, or refused — and SHALL refuse any note whose resolved path lies
outside the resolved `agents/` directory of the vault root: a `people` or
`..` component, or a symlink (or symlinked parent folder) resolving
outside. On a refused path the command SHALL exit 1 with a plain message
saying the path was refused (agent notes only) and SHALL NOT suggest
creating the note; on a missing note it SHALL exit 1 with the
create-the-note next action. Reading a regular note inside `agents/`, with
or without the leading `agents/` component, is unchanged. Satisfies TOB-2
and TOB-6, and enforces REQ-vault-5 in code for `tob vault read`.

Acceptance Criteria:

- A note inside `agents/` (with or without the leading `agents/`
  component) prints its contents and exits 0.
- A note that is, or sits under, a symlink resolving outside the resolved
  `agents/` directory (e.g. into `people/`) exits 1, prints a refusal line,
  prints no note contents and no create-the-note suggestion.
- A missing note inside `agents/` exits 1 with the create-the-note next
  action.
- The existing read tests (present note, missing note, `people` path) pass
  against the typed result, same inputs and same behaviour.
