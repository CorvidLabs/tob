# Docs

`docs/VAULT.md` gets a short "Boundary" section (the only doc change):

- The `agents/` refusal (read and index) is a **path-level policy gate**
  on a single-user Mac, not an OS permission boundary: it exists because
  agents must never read `people/`, not because the OS keeps the two
  folders apart.
- What it catches: `people`/`..` components, symlinked notes or symlinked
  parent folders resolving outside the resolved `agents/` directory
  (`vault read`), and — after this change — symlinked or non-regular
  `.md` entries in `agents/` (`vault index` skips them instead of
  listing and reading them).
- What it cannot catch: hardlinks (a hardlink inside `agents/` to an
  outside file resolves inside and is read — path checks cannot detect
  hardlinks), and the read's check-then-open is not atomic even with the
  TOCTOU re-check (the re-check narrows the window to the instant
  between it and the open). Same-user reality: an adversarial same-user
  process can bypass any path-level gate; the gate is agent discipline.

The index bullet in the commands section gains one clause: the index
lists regular notes only (symlinks and other non-regular entries are
skipped).

No requirement text is hand-edited anywhere: the two requirement updates
(REQ-vault-12, REQ-core-28) apply only through the approved deltas.

`changelog.d/` gains one entry for the fix round.
