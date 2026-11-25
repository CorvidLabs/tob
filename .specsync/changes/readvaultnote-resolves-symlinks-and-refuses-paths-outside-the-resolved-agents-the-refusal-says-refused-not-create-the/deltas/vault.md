# Delta — vault

Quest q-4 dogfood finding: `tob vault read`'s path check only refuses literal
`people` and `..` components and never resolves symlinks, so a symlinked note
(or a note under a symlinked folder) inside `agents/` can read a file that
resolves outside `agents/` — including `people/` — bypassing REQ-vault-5.
Its single failure message also suggests creating the note even when the
failure is a refusal. This change makes `tob vault read` resolve symlinks,
refuse any path outside the resolved `agents/` directory, and say so.

## MODIFIED

### REQUIREMENT REQ-vault-5

**Agents SHALL never read or write `people/` inside the vault.** Human notes
(one folder per person) are Leif's personal records. This rule is a SHALL of
the vault contract (Leif, 2026-11-21: kept as a rule of the vault and package
contracts rather than a tob-wide criterion — see the project's HI criteria
file), and it binds every agent tool that reaches the vault by any means.
`tob vault` now enforces the rule in code: `tob vault new` refuses any folder
path containing a `people` or `..` component (agent notes only); `tob vault
find` searches `agents/` only unless `--all` is passed, and `--all` is for
humans; `tob vault ls` lists `agents/` by default; `tob vault read` resolves
symlinks and refuses any note whose resolved path lies outside the resolved
`agents/` directory — a `people` or `..` component, or a symlink (or symlinked
parent folder) pointing outside — and its refusal SHALL say the path was
refused (agent notes only) and SHALL NOT suggest creating the note.

Acceptance Criteria:

- `tob vault new people/leif/x Title` (any folder containing `people` or
  `..`) fails with `vault new: tob vault new writes agent notes only; people
  write in their own vault (Obsidian)` and exits 1.
- `tob vault find <regex>` without `--all` returns matches only from
  `agents/`; content under `people/` is not searched.
- `tob vault find --all <regex>` also searches `people/` (human use).
- `tob vault ls` lists `agents/` by default.
- A note inside `agents/` that is, or sits under, a symlink resolving outside
  the resolved `agents/` directory (e.g. into `people/`) is refused by
  `tob vault read`: exit 1, a line saying the path was refused, no note
  contents printed, no create-the-note suggestion.
- A missing note inside `agents/` still exits 1 and keeps the
  create-the-note next action.
