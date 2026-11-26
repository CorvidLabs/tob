# Design

## Index: list only regular files (Fable item 5)

`Vault.indexEntries(agentsDir:)` currently filters directory entries by
`pathExtension == "md"` only. The filter gains a regular-file check via
`URL.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])`:
an entry is indexed only when `isSymbolicLinkKey != true` **and**
`isRegularFileKey == true`.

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
