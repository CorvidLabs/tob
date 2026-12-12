---
module: pi
version: 1
status: draft
files:
  - pi-extensions/tob.ts
  - pi-extensions/omlx-status.ts
  - pi-extensions/tob.test.ts

db_tables: []
depends_on: []
---

# Pi

## Purpose

Document this module's responsibility, inputs, outputs, and ownership boundaries.

## Public API

Pi's `/context` command is supplied by the user-installed `pi-context-view`
package, which this module neither ships nor specs; the module ships no
`/context` or `/usage` extension and the absence of a `/context` requirement
is deliberate (TOB-22).

The rest of the prose that names `context-usage.ts` (the requirements intro
paragraph and the install-path constraint in `specs/pi/requirements.md`) is
updated as declared build work on `specs/pi/`, alongside the frontmatter —
deltas cannot reach it.

Build work on `specs/pi/` (declared affected paths, same pattern as the
2026-11-22 tob-vault change):

- `specs/pi/requirements.md` intro: drop `context-usage.ts` from the extension
  list; add one sentence that Pi's `/context` comes from the user-installed
  `pi-context-view` package, which this module neither ships nor specs
  (TOB-22) — the absence is deliberate.
- `specs/pi/requirements.md` Constraints, install-path bullet: the live
  extensions are `tob.ts` and `omlx-status.ts` only.
- `specs/pi/testing.md`: drop the REQ-pi-7 coverage row, the `/context`
  manual-QA checkbox, and the REQ-pi-7 gap entry; the coverage range becomes
  `REQ-pi-1` … `REQ-pi-6`.

## Invariants

1. Define an invariant that must remain true for supported inputs.

## Behavioral Examples

### Scenario: Core behavior

- **Given** precondition
- **When** action
- **Then** result

## Error Cases

| Condition | Behavior |
|-----------|----------|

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
