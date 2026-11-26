---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: context
---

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
