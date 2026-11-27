# The agent vault — `tob vault`

One vault, opened in Obsidian. Its root is `~/Vault`, override with the `TOB_VAULT`
environment variable (with `~` expanded).

```
~/Vault/
├── README.md            # layout + agent rule
├── agents/              # the agent notes — its own git repo
│   ├── AGENTS.md
│   ├── index.md
│   ├── models/
│   ├── projects/
│   ├── playbooks/
│   ├── decisions/
│   ├── lessons/
│   └── inbox/
└── people/              # human notes — symlink to a personal vault, or a new folder
    └── <name>/
```

## Layout

- `agents/` holds the agent notes: `models`, `projects`, `playbooks`, `decisions`,
  `lessons`, and `inbox`, plus `AGENTS.md` and `index.md`. New agent notes are written
  to `inbox/` (`tob vault new <folder> "<title>"`).
- `agents/` is its own git repo; `tob vault sync` rebuilds `agents/index.md`, then runs
  `git add -A` and commits inside it and never pushes.

## The agent rule

Agents never read `people/`. `tob vault find '<regex>'` searches `agents/` only unless
`--all` is passed; `--all` is for humans.

The rule is code-enforced, not only documented: `tob vault new <folder> "<title>"` refuses
any folder containing a `people` or `..` component, `tob vault find <regex>` searches
`agents/` only unless `--all` is passed (the human escape hatch), and `tob vault read
<path>` resolves symlinks and refuses any path outside the resolved `agents/` directory
— its refusal says the path was refused (agent notes only) rather than suggesting a new
note. `tob vault index` lists regular notes only: a symlinked `.md` entry (or any other
non-regular entry) under `agents/` is skipped, so the index never follows a link out of
`agents/` and never titles a note it would refuse to read.

### Boundary

The `agents/` refusal is a **path-level policy gate** on a single-user Mac, not an OS
permission boundary: it exists so that agents never read `people/`, not because the OS
keeps the folders apart. Same reality sets its limits:

- **Symlinks are caught** — on the read path (a symlinked note, or a symlinked parent
  folder, resolving outside the resolved `agents/` is refused; the read re-checks the
  resolved path at the last instant before opening) and on the index path (symlinked or
  non-regular entries are skipped).
- **Hardlinks pass by design.** A hardlink inside `agents/` to an outside file resolves
  inside and is read: path-level checks cannot detect hardlinks at all.
- **The read's check-then-open is not atomic.** The re-check narrows the window to the
  instant between the re-check and the open; closing it fully would need
  `O_NOFOLLOW`/fstat-on-fd semantics.

On one user's Mac the gate is agent discipline (agents never read `people/`), not
protection against a malicious same-user process — which could bypass any path-level
gate.

## Adding a personal vault

`tob vault add <name> [<path>]`:

- with `<path>` (an existing directory): symlink `people/<name>` to it (absolute path),
- without: create the folder `people/<name>/` with a `README.md` stub.

It refuses when `people/<name>` already exists, and refuses paths that are missing or
not directories.

## Notes and index

- `tob vault new <folder> "<title>"` creates `<yyyy-MM-dd>-<slug>.md` in a folder
  relative to `agents/` (agent notes only — `people/` writes go in the person's own
  vault via `tob vault add`).
- `tob vault index` rebuilds `agents/index.md` from the `title:` front matter (a
  value in surrounding YAML quotes, `title: "X"` or `title: 'X'`, is listed as
  `X`), falling back to the file name without its `.md` extension — the
  extension, not one character; regular notes only (symlinked and other
  non-regular entries are skipped); sections in models → projects → playbooks →
  decisions → lessons → inbox order.

## Commands

`tob vault <init|add|new|find|ls|index|sync|push|path>`.
