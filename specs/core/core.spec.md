---
module: core
version: 1
status: draft
files:
  - Sources/tob/Tob.swift
  - Sources/tob/Providers.swift
  - Sources/TobKit/ProjectScan.swift
  - Sources/TobKit/ProviderRegistry.swift
  - Sources/TobKit/TobKit.swift
  - Sources/TobKit/Logging.swift
  - Sources/TobKit/Shell.swift
  - Sources/TobKit/Hc.swift
  - Sources/TobKit/Chough.swift
  - Sources/TobKit/Harness.swift
  - Sources/TobKit/AgentCommandHarness.swift
  - Sources/TobKit/HerdrHarness.swift
  - Sources/TobKit/Seat.swift
  - Sources/TobKit/SpecSync.swift
  - Sources/TobKit/HumanIntent.swift
  - Sources/TobKit/Character.swift
  - Sources/TobKit/PartyDps.swift
  - Sources/TobKit/Party.swift
  - Sources/TobKit/Council.swift
  - Sources/TobKit/EvidenceLedger.swift
  - Sources/TobKit/HarnessSessionStore.swift
  - Sources/TobKit/SeatsConfig.swift

db_tables: []
depends_on: []
---

# Core

## Purpose

Document this module's responsibility, inputs, outputs, and ownership boundaries.

## Public API

The herdr backend SHALL record each turn's outcome in the session record when it
observes the turn; a turn no tob process waited on SHALL record `.unobserved`;
`wait` on a recorded turn SHALL return that turn's recorded outcome and SHALL NOT
resend the input.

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

- The section describes the slice itself: §12 of docs/DESIGN-provider-layer.md
  states the 0.3.2-sized first implementation slice (Fable r7) —
  `ProviderRegistry` (read + validate `providers.toml`, resolve per §4: seat
  binding → built-in `omlx` default, no global selection, F3, with the
  origin-bound key contract of §3.3) + `tob providers list` + `tob providers
  test` (the generic probe of §6: `GET <base>/models` with the resolved key).
  Deferred: `providers add`, any global selection surface, cloud worked
  examples beyond the default profile, the design's open questions. Tests use
  a URLProtocol-level fake — no live server, no mock server process.

## Change Log

| Date | Author | Change |
|------|--------|--------|
