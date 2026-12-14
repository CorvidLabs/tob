---
spec: vault.spec.md
---

# Vault — requirements

`Sources/TobKit/Vault.swift` — the agent vault module. One vault at `~/Vault` (override
with `TOB_VAULT`) whose `agents/` tree holds the agent notes as its own git repo and
whose `people/<name>` folders hold human notes (symlinked or new). The `tob vault`
command tree consumes it: it creates, extends, searches, lists, indexes, commits and
pushes the agent vault. Agents never read or write `people/` (REQ-vault-5).

## Requirements

### REQ-vault-5 — Agents never touch `people/`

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

### REQ-vault-6 — Vault root resolution

The vault root SHALL default to `~/Vault`; the `TOB_VAULT` environment variable SHALL
override it, and a leading `~` SHALL expand to the home directory. `tob vault` with no
subcommand and `tob vault path` SHALL print the resolved root path.

Acceptance Criteria:

- With no `TOB_VAULT`, `tob vault path` prints `<home>/Vault`.
- With `TOB_VAULT=/tmp/x` (or a `~/…` path), `tob vault path` prints the expanded path.
- Satisfies TOB-2 (stable output).

### REQ-vault-7 — `tob vault init`

`tob vault init` SHALL create the root, the `agents/` folder set, `people/`, and a
root `README.md` that documents the layout and the `people/` rule. It SHALL print one
`created <path>` line per created path, sorted; it SHALL be idempotent — a second run
creates nothing and prints `nothing to create: <root> already holds the vault layout`
— and SHALL never overwrite existing content. It SHALL initialize `agents/` as a git
repository (`git init` when `agents/.git` is absent) so the layout's documented
contract — `agents/` is its own git repo and `tob vault sync` commits there — holds
for a fresh vault; the initialization is not one of the printed created paths, never
re-runs on an `agents/` that already holds a repository, and never overwrites existing
content (dogfood q-21-3, 2026-12-14: a vault from `tob vault init` could not
`tob vault sync` because init did not git init).

Acceptance Criteria:

- On a fresh root, every printed path exists afterwards.
- A second `init` prints the nothing-to-create line and changes no file.
- On a fresh root, `agents/` is a git repository afterwards and `tob vault sync`
  commits inside it; an `agents/` that already holds a repository is never
  re-initialized.
- Satisfies TOB-2, TOB-6.

#### Source

Quest q-21-3 (tob 0.6.0 scratch-HOME dogfood, 2026-12-14): `tob vault init` did not
git init, and `tob vault sync` exited 1 with `fatal: not a git repository`. The vault
spec already documents `agents/` as its own git repo; this delta makes init realize
that contract for a fresh vault. Criteria TOB-6, TOB-8 (hi/tob.md).

### REQ-vault-8 — `tob vault add`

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

### REQ-vault-9 — `tob vault new`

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

### REQ-vault-10 — `tob vault find`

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

### REQ-vault-11 — `tob vault ls`

`tob vault ls [<folder>]` SHALL print the sorted child names of `agents/` by default,
or of the folder relative to the root (such as `agents/inbox`, `people`,
`people/<name>`). A missing folder SHALL exit 1 with `vault ls: no such folder: <f>`
on stderr.

Acceptance Criteria:

- `ls` lists the `agents/` children sorted.
- `ls people` lists the person folders; `ls no-such` exits 1.
- Satisfies TOB-2, TOB-6.

### REQ-vault-12 — `tob vault index`

`tob vault index` SHALL rebuild `agents/index.md` from the agent notes'
front-matter titles, falling back to the file name without its trailing
`.md` extension (never the file name truncated by one character), and
SHALL print `wrote <path>`. A front-matter title surrounded by a matching
pair of YAML quotes — `title: "X"` or `title: 'X'` — SHALL be indexed
without the surrounding quotes. The index SHALL list only regular files:
an entry under `agents/` that is a symbolic link (or otherwise not a
regular file) is skipped, and its target is never read or titled.

Acceptance Criteria:

- After adding a titled note, `index` lists that note in `agents/index.md`.
- A note without a front-matter `title:` is listed by its file name
  without the `.md` extension: `inbox/2026-11-25-hello-world.md` appears
  as `2026-11-25-hello-world`, never as `2026-11-25-hello-world.m`.
- A note whose front matter is `title: "X"` (or `title: 'X'`) is listed
  as `X`, without the quotes; an unquoted `title: X` is unchanged.
- A symlinked `.md` entry under `agents/` (e.g. `agents/inbox/x.md`
  pointing at `people/leif/n.md`) is not listed, and its target's title
  never appears in the rebuilt `agents/index.md`; regular notes are still
  listed.
- Satisfies TOB-2, TOB-8, and enforces REQ-vault-5 in code for
  `tob vault index`.

### REQ-vault-13 — `tob vault sync`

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

### REQ-vault-14 — `tob vault push`

`tob vault push` SHALL run `git pull --rebase` then `git push` inside `agents/` —
Leif's call, never automatic — and SHALL exit 1 with `vault push failed: <error>` on
stderr on failure.

Acceptance Criteria:

- A push attempt against a repo with no remote exits 1 with the failure line.
- Satisfies TOB-6.

## Constraints

- **Local only (TOB-5).** Filesystem access to the vault root only; `tob vault sync`
  commits locally and never pushes; only `tob vault push` pushes, on Leif's call.
- **Plain markdown only.** The vault is treated as markdown files; no Obsidian app
  state, plugins, or binary formats are read or written.
- **The vault root is resolved once.** The root comes from `TOB_VAULT` or `~/Vault` in
  one place (`Vault.resolveRoot`); command handlers never hard-code it.
- **Personal data.** The vault contains Leif's personal notes; `people/` is off-limits
  to agents (REQ-vault-5), enforced in code.
- **`tob vault init` never overwrites;** note writes are atomic.

## Out of Scope

- Leif's personal vaults beyond the one vault root: separate stores, separate rules.
- HI criterion files (`hi/` directories): read/written by `HumanIntentClient` in the
  core module, not by this vault module.
- The `tob context` briefing's recent-notes section: consumer behaviour, core module
  (REQ-core-7); it reads the vault module's `agents/` tree.

### REQ-vault-15

**The vault case bindings in `.chough/cases/vault.cases.toml` SHALL invoke
their tests through chough's `command` adapter running
`swift test --filter <test>`, and SHALL NOT reference the `cargo-test`
adapter**, because tob is a Swift package and no Cargo project exists in the
repository. A binding whose `expect_output` fragment never matches its named
test SHALL be treated as a binding defect, not a test failure.

**Acceptance Criteria:**

1. Every `TC-vault-*` binding declares `adapter = "command"` with a
   `swift test --filter` invocation.
2. `grep -c 'cargo-test' .chough/cases/vault.cases.toml` returns 0.
3. At least one rewritten binding has a real passed observation recorded via
   `chough cases run`.

