---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: research
---

# Research

Current code (read-only investigation):

- `TobKit.readVaultNote` (shared kit, line ~246): splits the relative
  path, accepts a leading `agents/` component, refuses any `people` or
  `..` component, joins the rest onto `<root>/agents/`, and reads the
  file if it exists. No symlink resolution anywhere; a symlink inside
  `agents/` that points outside is read as-is.
- The vault read command handler (command source, line ~2104): one
  failure path for the nil result — `TobFailure(failed: "note read",
  nextAction: "run 'tob vault new <folder> \"<title>\"' to create the
  note")`. Refusal and missing are indistinguishable to it today, which
  is why the result must be typed.
- `Vault.resolveRoot` resolves the vault root from `TOB_VAULT` or the
  home vault in one place; the containment check should resolve against
  the `agents/` directory of that resolved root (both sides resolved, so
  a symlinked root still contains correctly).
- Precedent for the redacted path record: the seats-harness change
  (approved 2026-11-25) stores
  `<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`
  in `affected_paths` and notes the real path in its change.md record
  note, per Leif's option-1 ruling (pi chat t14z, 2026-11-25): the host
  name collides with the tool name; handle it in the change records, not
  in chough.
- No docs page documents `tob vault read`'s refusal today;
  `docs/VAULT.md`'s "The agent rule" names only `new` and `find`.
