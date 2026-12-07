---
module: vault
version: 1
status: draft
files:
  - Sources/TobKit/Vault.swift

db_tables: []
depends_on: []
---

# Vault

## Purpose

The `tob vault` command and the `Vault` module: one vault at `~/Vault` (override with
`TOB_VAULT`) whose `agents/` tree holds the agent notes as its own git repo and whose
`people/<name>` folders hold human notes (symlinked or new). `tob vault` creates,
extends, searches, lists, indexes, commits and pushes the agent vault; agents never
read or write `people/` (REQ-vault-5).

## Public API

Clarified wording only (no behavior change): the module's owned sources that
this change's diff touches are covered by the core change (REQ-core-54); the
spec's own requirements, invariants and behavioral examples are unchanged.

## Invariants

1. The vault root is resolved from `TOB_VAULT` or `~/Vault` in one place
   (`Vault.resolveRoot`); command handlers never hard-code it.
2. `tob vault new` never writes outside `agents/`.
3. `tob vault find` never searches `people/` without `--all`.
4. `tob vault sync` never pushes; only `tob vault push` pushes, on Leif's call.
5. `tob vault init` never overwrites; note writes are atomic.

## Behavioral Examples

### Scenario: Core behavior

- **Given** precondition
- **When** action
- **Then** result

## Error Cases

| Error | Exit | Message |
|-------|------|---------|
| invalid name | 1 | `invalid name: <n> (must match ^[a-z0-9][a-z0-9-]*$)` |
| already exists | 1 | `people/<n> already exists` (add) / `exists: <file>` (new) |
| missing folder | 1 | `no folder: <f>` (add) / `no folder <f> in the vault` (new) / `vault ls: no such folder: <f>` (ls) |
| git failure | 1 | the git message / `vault push failed: <error>` |
| agent notes only | 1 | `tob vault new writes agent notes only; people write in their own vault (Obsidian)` |
| find no match | 1 | (no output) |

## Dependencies

### Consumes

| Module | What is used |
|--------|-------------|

### Consumed By

| Module | What is used |
|--------|-------------|

## Change Log

| Date | Author | Change |
|------|--------|--------|
