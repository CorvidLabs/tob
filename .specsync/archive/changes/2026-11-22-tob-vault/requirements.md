---
change: tob-vault
artifact: requirements
---

# Requirements

The semantic deltas carry the requirement changes; this artifact summarizes them:

- `specs/vault` (deltas/vault.md): REMOVED REQ-vault-1..4 (the ObsidianClient retires
  with `tob notes`); MODIFIED REQ-vault-5 (the `people/` rule kept, now enforced in
  code by `tob vault new`/`find`/`ls`); ADDED REQ-vault-6..14 for `tob vault path`,
  `init`, `add`, `new`, `find`, `ls`, `index`, `sync`, `push`.
- `specs/core` (deltas/core.md): MODIFIED REQ-core-1 (subcommand list: `notes` out,
  `vault` in), REQ-core-2 (env vault line → the one-vault root), REQ-core-7 (briefing's
  recent notes read the agent vault `agents/`; `tob context search` removed — Leif:
  "Point briefing at agents/, drop search (Recommended)") and REQ-core-10
  (`TobKit.vaultRoot` replaces `lifeNotesVault`); REMOVED REQ-core-8 (`tob notes` retired).
- `specs/pi` (deltas/pi.md): MODIFIED REQ-pi-1 (failing-command example on the vault
  command
  bogus`; static description lists the current subcommands). The picker and completions
  derive from `tob --experimental-dump-help` and adapt automatically (REQ-pi-2/3
  unchanged).

Each delta requirement carries SHALL sentences, acceptance criteria and the TOB
criteria it satisfies (TOB-2, TOB-5, TOB-6, TOB-8; REQ-vault-5 is the recorded
`people/` rule).

<!-- Completed 2026-11-22 before approval. -->