---
spec: vault.spec.md
---

# Vault — testing

## Automated Testing

There is **no dedicated XCTest suite for the vault client today** —
`Tests/TobKitTests/` contains only `DashboardTests.swift`, `OmlxTests.swift`, and
`ImageModelsTests.swift`. `ObsidianClient` is covered indirectly by:

| Test File | Type | What It Covers |
|-----------|------|----------------|
| `.github/workflows/ci.yml` (steps "Build"/"Test") | CI | `swift build` + `swift test` compile `Obsidian.swift` under Swift 6 / StrictConcurrency. |

Gap (honest): none of `listNotes`, `read`, `appendEntry`, or `search` has a unit test —
no temp-vault fixtures exist yet, and there is no automated check for the `people/`
rule (REQ-vault-5) either. TOB-9 is not yet met for this module; the manual flows below
are the only coverage.

## Manual Testing

All flows use a **scratch vault** (e.g. `export` a temp dir and point an
`ObsidianClient` at it via a small Swift snippet, or temporarily test against a copy of
`~/Private/notes` — never mutate the real vault in tests):

- [ ] `tob notes list`: every `.md` note under `~/Private/notes` (nested folders included)
  appears once, sorted, as a vault-relative path; dotfiles and non-`.md` files are
  absent (REQ-vault-1).
- [ ] `tob notes list` with the vault dir missing (e.g. on a machine without
  `~/Private/notes`): prints nothing and exits 0 (REQ-vault-1).
- [ ] `tob notes read <existing note>`: prints the exact file contents (REQ-vault-2).
- [ ] `tob notes read nope.md`: prints `note not found: nope.md`, exit 0 (REQ-vault-2).
- [ ] `tob notes append scratch/Test "First" "Body one"` → file created with exactly
  `\n---\n### First\n_<ISO-8601>_\n\nBody one\n` (REQ-vault-3).
- [ ] `tob notes append scratch/Test "Second" "Body two"` → both entries present, in
  order, first entry byte-identical to before (REQ-vault-3).
- [ ] `tob context search <word known to be in a note>`: returns the note with a
  `…snippet…` around the first hit (REQ-vault-4).
- [ ] Case-insensitivity: `tob context search "WORLD"` finds a note containing `world`
  (REQ-vault-4).
- [ ] Multi-note match: a query hitting several notes returns all, in path order, one
  snippet each (REQ-vault-4).
- [ ] `tob context` briefing: the vault section lists the five most recent notes (the
  client's `listNotes` sorted output) (REQ-vault-1, consumer behaviour).
- [ ] `people/` rule: confirm no `tob` command or Pi extension in this repo references
  `people/` paths (e.g. `rg -n "people/" Sources/ pi-extensions/ tools/`); the rule is
  enforced by contract + house rules, not by a code filter — see REQ-vault-5
  (unverified: no automated enforcement exists).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| Vault root missing | `listNotes`/`search` → empty; `read` → nil; `appendEntry` creates the file + parent dirs. |
| Note in a deeply nested new folder | `appendEntry` creates all intermediate directories. |
| Non-UTF-8 or unreadable note | `search` skips it (read guard); `read` returns nil. |
| Query shorter than the note and matching late in the file | Snippet is clipped at file start (60 chars before the hit, limited by the string start). |
| Query matching a note multiple times | One snippet, from the first hit only. |
| Query with no match | `search` returns `[]`; `tob context search` prints the no-match line. |
| Very long note | Read/search are whole-file reads (no streaming) — fine at personal-vault scale; noted as a scaling limit. |
| Concurrent append from two processes | Atomic writes avoid torn files, but last-writer-wins on the read-modify-write: entries can interleave per whole-entry, not per byte. |
| `people/…` path passed to the client APIs | The generic client would happily read/write it — the contract (REQ-vault-5) forbids agents from doing so; no code guard exists today. |
