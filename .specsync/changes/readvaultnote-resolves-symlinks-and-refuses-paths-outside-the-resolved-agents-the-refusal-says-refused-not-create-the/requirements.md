---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: requirements
---

# Requirements

R1 (symlink containment): `readVaultNote` SHALL resolve the requested path
against the resolved `agents/` directory, following symlinks, and SHALL
treat any target whose resolved location lies outside that directory as
refused — including a `people` or `..` component (existing behaviour) and a
symlinked note or symlinked parent folder pointing outside.

R2 (typed result): the read result SHALL distinguish three outcomes —
contents, missing (inside `agents/`), refused (outside `agents/`) — so the
caller can choose the failure message.

R3 (message): `tob vault read` on a refused path SHALL exit 1 with a plain
message that says the path was refused (agent notes only) and SHALL NOT
suggest creating the note. On a missing note it keeps the current
create-the-note next action. Satisfies TOB-2, TOB-6.

R4 (no behaviour loss): reading a regular note inside `agents/`, with or
without the leading `agents/` component, is unchanged; the existing tests
for present, missing and `people` paths pass against the new API.

Canonical requirements: REQ-core-26 is added (core module, the vault read
command contract — see `deltas/core.md`) and REQ-vault-5 is modified (vault
module, the people/ enforcement list — see `deltas/vault.md`).
