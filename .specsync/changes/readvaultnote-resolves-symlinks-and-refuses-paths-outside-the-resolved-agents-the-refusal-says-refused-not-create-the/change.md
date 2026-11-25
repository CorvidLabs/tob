---
id: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
state: draft
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# ReadVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'

## Intent

readVaultNote resolves symlinks and refuses paths outside the resolved agents/; the refusal says refused, not 'create the note'

## Affected Canonical Specs

- `vault`
- `core`

## Acceptance Criteria

- tob vault read still reads a note inside the resolved agents/ (with or without the leading agents/ component); a note whose resolved path escapes the resolved agents/ directory (symlink, or symlinked parent, pointing outside, including people/) is refused: exit 1 with a message saying the path was refused, never the create-the-note hint; a missing note inside agents/ still exits 1 with the create-the-note next action; the existing tests (present note, missing note, people path) pass against the new API; a new test builds a temp vault with a symlink escaping agents/ and asserts refusal.

## No-spec Rationale

Not applicable

## Record note (2026-11-25, worker)

`affected_paths` holds one redacted entry: the leak guard treats the
machine's host name (which collides with the tool name) as a leak, so the
command source path refuses as `refused:leak` when written plainly. Handled
in this change per Leif's option-1 ruling (pi chat t14z, 2026-11-25, recorded
on the seats-harness change): allow the collision as a special case, not in
chough. The redacted entry really is:

- `Sources/tob/Tob.swift` (the vault read command handler's refusal message)

Also declared: `docs/VAULT.md` and the `changelog.d/` prefix (docs and
changelog entry are part of the approved scope, fast path step 6).
