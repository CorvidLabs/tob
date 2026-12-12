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

A provider key SHALL be storable by a command (never only via argv), and a 401 SHALL
report a masked key so no secret reaches output (TOB-4).

Pi's `/context` command is supplied by the user-installed `pi-context-view`
package, which this module neither ships nor specs; the module ships no
`/context` or `/usage` extension and the absence of a `/context` requirement
is deliberate (TOB-22).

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
