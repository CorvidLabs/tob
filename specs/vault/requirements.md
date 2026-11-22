---
spec: vault.spec.md
---

# Vault — requirements

`Sources/TobKit/Vault.swift` — the agent vault module. It owns the one vault root (default
`~/Vault`, override with `TOB_VAULT`), the `agents/` tree of agent notes, and the
`people/<name>` tree of human notes; the `tob vault` command tree consumes it, and the
`tob context` briefing's recent-notes section reads its agent notes.

## Requirements

### REQ-vault-1 — Listing notes

`ObsidianClient.listNotes()` SHALL list all markdown notes in the vault recursively:
every file with a `.md` extension under the vault root, skipping hidden files (and
package-descendant metadata), returned sorted by full path. A missing vault root SHALL
yield an empty list, not an error.

Acceptance criteria:
- In a scratch vault, `listNotes()` returns every `.md` file in nested folders, sorted,
  and excludes hidden files (dotfiles) and non-markdown files.
- `ObsidianClient(vault: <missing dir>).listNotes()` == `[]`.
- `tob notes list` prints each path relative to the vault root, one per line
  (consumer, core module). Satisfies TOB-1, TOB-9.

### REQ-vault-2 — Reading notes

`ObsidianClient.read(relativePath:)` SHALL return the UTF-8 contents of the note at the
given vault-relative path, or `nil` when the file does not exist (missing files are a
normal result, not a failure).

Acceptance criteria:
- `read(relativePath: "README.md")` on an existing note returns the exact file
  contents.
- `read(relativePath: "missing.md")` returns `nil`; `tob notes read missing.md` prints
  `note not found: missing.md` and exits 0 (consumer behaviour, core module).

### REQ-vault-3 — Appending entries

`ObsidianClient.appendEntry(relativePath:title:body:)` SHALL append one timestamped
entry to the note, in the exact form
`\n---\n### <title>\n_<ISO-8601 timestamp>_\n\n<body>\n`. When the note (or its parent
directories) do not exist they SHALL be created, so the first append creates the note.
Writes SHALL be atomic. Repeated appends accumulate entries in call order.

Acceptance criteria:
- First append to a fresh path creates the file whose entire content is one entry.
- Second append leaves entry 1 intact and appends entry 2 after it.
- `tob notes append <path> <title> <body>` prints `appended to <path>` (consumer,
  core module). Satisfies TOB-6 (write failures throw).

### REQ-vault-4 — Full-text search

`ObsidianClient.search(containing:)` SHALL search all markdown notes for the query,
case-insensitively, as a plain substring of the note contents. Each match SHALL be
returned as (note URL, snippet) where the snippet is the text around the **first** hit —
up to 60 characters before the match start and 60 characters after the match end —
trimmed of leading/trailing whitespace and newlines folded to spaces. Results SHALL be
sorted by note path. Unreadable files are skipped; a missing vault yields no results.

Acceptance criteria:
- A query matching two notes returns both, in path order, each with a single snippet
  (first hit only).
- `search(containing: "HELLO")` finds a note containing `hello` (case-insensitive).
- `tob context search <query>` prints `🔍 Vault search: '<query>' — N match(es)` with
  relative paths and `…snippet…` lines, or the no-match/vault-missing lines (consumer,
  core module). The search is the real backend — no stub — satisfying TOB-9.

### REQ-vault-5 — Agents never touch `people/`

**Agents SHALL never read or write `people/` inside the vault.** Human notes (one folder
per person) are Leif's personal records; the vault access layer exists for the agent-
facing parts of the vault only. This rule is a SHALL of the vault contract (Leif,
2026-11-21: kept as a rule of the vault and package contracts rather than a tob-wide
criterion — see `hi/tob.md`), and it binds every agent tool that uses `ObsidianClient`
or reaches the vault by any other means.

Acceptance criteria:
- This contract records the rule; no `tob` command, Pi extension, or agent template
  targets `people/` paths through `tob notes`, `tob context`, or the client API.
- The client's generic APIs (`listNotes`, `read`, `appendEntry`, `search`) are
  unqualified by design — enforcement today is by this contract and by house rules,
  **not** by a path filter in the code (unverified: there is no automated check that an
  agent never passes a `people/…` path). A future `tob vault` command SHALL refuse
  `people/…` paths explicitly.

## Constraints

- **Local only (TOB-5).** Filesystem access to the vault root only; no network, no
  sync service.
- **Plain markdown only.** The vault is treated as markdown files; no Obsidian app
  state, plugins, or binary formats are read or written.
- **Read-only by default.** The only writing path is `appendEntry` (an append, never a
  rewrite of existing content); `read` and `search` never modify.
- **Vault root is resolved once.** The vault module resolves the root from the `TOB_VAULT`
  override or the home `Vault` directory (`Vault.resolveRoot`); the TobKit exposes it as
  `vaultRoot` (core module).
- **Personal data.** The vault contains Leif's personal notes; agent access is limited
  to what the contracts above describe, and `people/` is off-limits (REQ-vault-5).

## Out of Scope

- The `tob vault` command behaviour — core module; this contract covers the vault module
  the commands drive.
- The agent vault at `~/Agents/vault` (managed by `vault`/`tob vault` per house rules)
  and Leif's other personal vaults: separate stores, separate rules.
- HI criterion files (`hi/` directories): read/written by `HumanIntentClient` in the
  core module, not by this vault client.
