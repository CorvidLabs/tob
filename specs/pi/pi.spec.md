---
module: pi
version: 1
status: draft
files:
  - pi-extensions/tob.ts
  - pi-extensions/omlx-status.ts
  - pi-extensions/context-usage.ts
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
