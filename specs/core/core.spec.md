---
module: core
version: 1
status: draft
files:
  - Sources/tob/Tob.swift
  - Sources/TobKit/TobKit.swift
  - Sources/TobKit/Logging.swift
  - Sources/TobKit/Shell.swift
  - Sources/TobKit/Hc.swift
  - Sources/TobKit/Chough.swift
  - Sources/TobKit/Harness.swift
  - Sources/TobKit/HerdrHarness.swift
  - Sources/TobKit/Seat.swift
  - Sources/TobKit/SpecSync.swift
  - Sources/TobKit/HumanIntent.swift
  - Sources/TobKit/Character.swift
  - Sources/TobKit/PartyDps.swift

db_tables: []
depends_on: []
---

# Core

## Purpose

Document this module's responsibility, inputs, outputs, and ownership boundaries.

## Public API

### Exported Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|

### Exported Types

| Type | Description |
|------|-------------|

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

- The quest store surface (`Sources/TobKit/Quest.swift`) moves out of core's owned
  files into the new `quest` module; `Sources/TobKit/PartyDps.swift` (party DPS,
  shipped in #44) joins core's owned files. Frontmatter `files:` edits applied
  directly under the fix-19 precedent (REQ-image-9).

## First implementation slice

- §12's ProviderRegistry bullet now reads "resolve per §4 (seat binding →
  built-in `omlx` default; no global selection, F3)" — matching §4's "no
  per-field precedence orders" — replacing the stale "per §4's precedence".
- The section reference in this spec says §12 (was §11, which is now the
  Handoff summary section).

## Change Log

| Date | Author | Change |
|------|--------|--------|
