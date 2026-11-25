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
note.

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
  extension, not one character; sections in models → projects → playbooks →
  decisions → lessons → inbox order.

## Commands

`tob vault <init|add|new|find|ls|index|sync|push|path>`.
