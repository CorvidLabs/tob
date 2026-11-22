# Delta — vault

Leif decided (2026-11-21; recorded on session ship-010 by Claude (Claude Code, hc t91),
a relayed claim later confirmed by Leif as his own words): one vault at `~/Vault`
managed by `tob vault` — `agents/` (its own git repo) and `people/<name>` (a symlink
to an existing personal vault or a new folder); agents never read or write `people/`.
`tob notes` is retired into `tob vault` ("Retire it into tob vault (Recommended)").
The implementation verified on `feat/tob-vault` (head e5b7d9c, 22 VaultTests) is the
source of this delta's behaviour.

## REMOVED

### REQUIREMENT REQ-vault-1

Retired with the ObsidianClient. `tob notes` is retired into `tob vault` (Leif's
recorded decision) and the plain Obsidian client is removed; the vault module is
replaced by `Sources/TobKit/Vault.swift` and the `tob vault` command (see ADDED).

### REQUIREMENT REQ-vault-2

Retired with the ObsidianClient: note reading moves to the vault module's own
implementation; `tob notes read` no longer exists.

### REQUIREMENT REQ-vault-3

Retired with the ObsidianClient: note writing moves to `tob vault new` (dated agent
notes) and `tob vault add` (people folders).

### REQUIREMENT REQ-vault-4

Retired with the ObsidianClient: full-text search moves to `tob vault find`
(ripgrep-backed, `agents/` only unless `--all`).

## MODIFIED

### REQUIREMENT REQ-vault-5

**Agents SHALL never read or write `people/` inside the vault.** Human notes (one
folder per person) are Leif's personal records. This rule is a SHALL of the vault
contract (Leif, 2026-11-21: kept as a rule of the vault and package contracts rather
than a tob-wide criterion — see the project's HI criteria file), and it binds every
agent tool that reaches the vault by any means. `tob vault` now enforces the rule in
code: `tob vault new` refuses any folder path containing a `people` or `..` component
(agent notes only); `tob vault find` searches `agents/` only unless `--all` is passed,
and `--all` is for humans; `tob vault ls` lists `agents/` by default.

Acceptance Criteria:

- `tob vault new people/leif/x Title` (any folder containing `people` or `..`) fails
  with `vault new: tob vault new writes agent notes only; people write in their own
  vault (Obsidian)` and exits 1.
- `tob vault find <regex>` without `--all` returns matches only from `agents/`;
  content under `people/` is not searched.
- `tob vault find --all <regex>` also searches `people/` (human use).
- `tob vault ls` lists `agents/` by default.

## ADDED

### REQUIREMENT REQ-vault-6

The vault root SHALL default to `~/Vault`; the `TOB_VAULT` environment variable SHALL
override it, and a leading `~` SHALL expand to the home directory. `tob vault` with no
subcommand and `tob vault path` SHALL print the resolved root path.

Acceptance Criteria:

- With no `TOB_VAULT`, `tob vault path` prints `<home>/Vault`.
- With `TOB_VAULT=/tmp/x` (or a `~/…` path), `tob vault path` prints the expanded path.
- Satisfies TOB-2 (stable output).

### REQUIREMENT REQ-vault-7

`tob vault init` SHALL create the root, the `agents/` folder set, `people/`, and a
root `README.md` that documents the layout and the `people/` rule. It SHALL print one
`created <path>` line per created path, sorted; it SHALL be idempotent — a second run
creates nothing and prints `nothing to create: <root> already holds the vault layout`
— and SHALL never overwrite existing content.

Acceptance Criteria:

- On a fresh root, every printed path exists afterwards.
- A second `init` prints the nothing-to-create line and changes no file.
- Satisfies TOB-2, TOB-6.

### REQUIREMENT REQ-vault-8

`tob vault add <name> [<path>]` SHALL add a human note directory under `people/`:
`name` must match `^[a-z0-9][a-z0-9-]*$`; with `<path>`, `people/<name>` becomes a
symlink to `<path>`; without, `people/<name>` is created with a stub `README.md`.
It SHALL print `linked people/<name> -> <path>` or `created people/<name>` on success.
Failures SHALL exit 1 with one stderr line: `invalid name: <n> (must match
^[a-z0-9][a-z0-9-]*$)`, `people/<n> already exists`, or `no folder: <f>`.

Acceptance Criteria:

- `add leif /path/to/existing/vault` creates the symlink; `readlink people/leif`
  resolves to the given path.
- `add leif` twice: the second call exits 1 with `vault add: people/leif already
  exists` on stderr and prints nothing to stdout.
- `add Bad_Name` exits 1 with the invalid-name line.
- Satisfies TOB-2, TOB-6.

### REQUIREMENT REQ-vault-9

`tob vault new <folder> <title>` SHALL create a dated note
`<agents>/<folder>/yyyy-MM-dd-<slug>.md` (slug from the title, `inbox/` folder default
documented in help) with a front-matter title and a dated body template; it SHALL
accept a leading `agents/` prefix and SHALL refuse any path containing a `people` or
`..` component (agent notes only), an existing target file, or a missing folder,
printing the created path on success and exiting 1 with `vault new: <message>` on
stderr on failure.

Acceptance Criteria:

- `new inbox "Test note"` creates `agents/inbox/<today>-test-note.md` and prints its
  path; a second identical call exits 1 with `exists: <file>`.
- `new people/x T` and `new ../x T` exit 1 with the agent-notes-only message.
- `new no-such-folder T` exits 1 with `no folder <f> in the vault`.
- Satisfies TOB-2, TOB-6, TOB-8.

### REQUIREMENT REQ-vault-10

`tob vault find <regex> [--all]` SHALL search with `rg` resolved through PATH,
falling back to `/usr/bin/grep` when `rg` is absent; it SHALL search `agents/` only,
plus `people/` when `--all` is passed (human use). Output SHALL be the matcher's own
lines — each hit with one context line before and after and `--` separators between
match groups, as rg/grep emit them — with the vault-root prefix stripped, one line per
output line. It SHALL exit 1 with no output when nothing matches, and SHALL treat a
missing or unreadable path as no match, continuing the search.

Acceptance Criteria:

- A regex matching an `agents/` note prints its line(s) relative to the root.
- With matches only under `people/`, plain `find` exits 1 silently; `find --all`
  prints them.
- Satisfies TOB-2, TOB-6.

### REQUIREMENT REQ-vault-11

`tob vault ls [<folder>]` SHALL print the sorted child names of `agents/` by default,
or of the folder relative to the root (such as `agents/inbox`, `people`,
`people/<name>`). A missing folder SHALL exit 1 with `vault ls: no such folder: <f>`
on stderr.

Acceptance Criteria:

- `ls` lists the `agents/` children sorted.
- `ls people` lists the person folders; `ls no-such` exits 1.
- Satisfies TOB-2, TOB-6.

### REQUIREMENT REQ-vault-12

`tob vault index` SHALL rebuild `agents/index.md` from the agent notes' front-matter
titles (falling back to file names) and print `wrote <path>`.

Acceptance Criteria:

- After adding a titled note, `index` lists that note in `agents/index.md`.
- Satisfies TOB-2, TOB-8.

### REQUIREMENT REQ-vault-13

`tob vault sync [<message>]` SHALL rebuild the index, then `git add -A` and commit
inside `agents/` (message defaults to `Vault notes yyyy-MM-dd HH:mm`); it SHALL never
push. When the staged diff is empty it SHALL print `nothing to commit` and make no
commit. It SHALL refuse with a validation error when `agents/` is missing
(`no agents/ at <path>; run `tob vault init` first`).

Acceptance Criteria:

- After `sync`, `git -C agents status --porcelain` is empty and `git log -1` shows the
  commit; a second `sync` with no edits prints `nothing to commit`.
- Local only: no network access (TOB-5).
- Satisfies TOB-5, TOB-6.

### REQUIREMENT REQ-vault-14

`tob vault push` SHALL run `git pull --rebase` then `git push` inside `agents/` —
Leif's call, never automatic — and SHALL exit 1 with `vault push failed: <error>` on
stderr on failure.

Acceptance Criteria:

- A push attempt against a repo with no remote exits 1 with the failure line.
- Satisfies TOB-6.

## Modified

### SPEC SECTION Purpose

The `tob vault` command and the `Vault` module: one vault at `~/Vault` (override with
`TOB_VAULT`) whose `agents/` tree holds the agent notes as its own git repo and whose
`people/<name>` folders hold human notes (symlinked or new). `tob vault` creates,
extends, searches, lists, indexes, commits and pushes the agent vault; agents never
read or write `people/` (REQ-vault-5).

### SPEC SECTION Invariants

1. The vault root is resolved from `TOB_VAULT` or `~/Vault` in one place
   (`Vault.resolveRoot`); command handlers never hard-code it.
2. `tob vault new` never writes outside `agents/`.
3. `tob vault find` never searches `people/` without `--all`.
4. `tob vault sync` never pushes; only `tob vault push` pushes, on Leif's call.
5. `tob vault init` never overwrites; note writes are atomic.

### SPEC SECTION Error Cases

| Error | Exit | Message |
|-------|------|---------|
| invalid name | 1 | `invalid name: <n> (must match ^[a-z0-9][a-z0-9-]*$)` |
| already exists | 1 | `people/<n> already exists` (add) / `exists: <file>` (new) |
| missing folder | 1 | `no folder: <f>` (add) / `no folder <f> in the vault` (new) / `vault ls: no such folder: <f>` (ls) |
| git failure | 1 | the git message / `vault push failed: <error>` |
| agent notes only | 1 | `tob vault new writes agent notes only; people write in their own vault (Obsidian)` |
| find no match | 1 | (no output) |
