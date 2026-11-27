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

## Change Log

| Date | Author | Change |
|------|--------|--------|

## First implementation slice

- §11 states the 0.3.2-sized first implementation slice (Fable r7):
  `ProviderRegistry` + `tob providers list` + `tob providers test` (generic
  `GET <base>/models` probe), deferrals named, URLProtocol-fake testing.
  Additive only; no approved section modified.

