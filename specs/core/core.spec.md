---
module: core
version: 1
status: draft
files:
  - Sources/tob/Tob.swift
  - Sources/TobKit/TeamRoster.swift
  - Packages/RuneCore/Sources/RuneCore/RunePTY.swift
  - Packages/RuneCore/Sources/RuneCore/RuneResult.swift
  - Packages/RuneCore/Sources/RuneCore/RuneSession.swift
  - Packages/RuneCore/Sources/RuneCore/RuneSessionPending.swift
  - Packages/RuneCore/Sources/RuneCore/RuneParsersText.swift
  - Packages/RuneCore/Sources/RuneCore/RuneParsersDetect.swift
  - Packages/RuneCore/Sources/RuneCore/RuneScreen.swift
  - Packages/RuneCore/Sources/RuneCore/RuneTables.swift
  - Sources/TobKit/ComfyUI.swift
  - Sources/TobKit/Character.swift
  - Sources/TobKit/CharacterScorecard.swift
  - Sources/TobKit/CharacterProfile.swift
  - Sources/TobKit/ProviderRegistry.swift
  - Sources/tob/Commands/Providers.swift
  - Sources/TobKit/ComfyUIWorkflowTemplate.swift
  - Sources/TobKit/ComfyUIWorkflowBuilders.swift
  - Sources/TobKit/ComfyUIImage.swift
  - Sources/TobKit/ComfyUIHistory.swift
  - Sources/TobKit/ComfyUIStatus.swift
  - Sources/TobKit/ComfyUIClient.swift
  - Sources/tob/Commands/Agent.swift
  - Sources/tob/Commands/AgentStatus.swift
  - Sources/tob/Commands/Quest.swift
  - Sources/TobKit/BoardRenderer.swift
  - Sources/TobKit/MorningLessons.swift
  - Sources/tob/Commands/MorningLessons.swift
  - Sources/tob/Commands/VaultLedger.swift
  - Sources/tob/Commands/ImageVoice.swift
  - Sources/TobKit/RawHTTP.swift
  - Tests/TobKitTests/RawHTTPTests.swift
  - Sources/tob/Commands/Harness.swift
  - Sources/tob/Commands/Up.swift
  - Sources/tob/Commands/Update.swift
  - Sources/TobKit/SelfUpdate.swift
  - Sources/tob/Commands/AgentsCommand.swift
  - Sources/TobKit/AgentsLive.swift
  - Sources/tob/Commands/Dashboard.swift
  - Sources/tob/Commands/Show.swift
  - Sources/tob/Onboard.swift
  - Sources/tob/Surface.swift
  - Sources/TobKit/RuneHarness.swift
  - Sources/TobKit/PiSessionUsage.swift
  - Sources/TobKit/ProjectScan.swift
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
  - Sources/TobKit/DaemonRuneClient.swift
  - Sources/TobKit/DaemonHandle.swift
  - Sources/TobKit/TemplateBodyLoader.swift
  - Sources/TobKit/Party.swift
  - Sources/TobKit/Council.swift
  - Sources/TobKit/EvidenceLedger.swift
  - Sources/TobKit/EvidenceLedgerUsage.swift
  - Sources/TobKit/XpSources.swift
  - Sources/TobKit/HarnessSessionStore.swift
  - Sources/TobKit/SeatsConfig.swift
  - Sources/TobKit/GitWriterGuard.swift
  - Sources/tob/Commands/AgentSession.swift
  - Sources/tob/Commands/Task.swift
  - Tests/TobKitTests/NativeVerbsTests.swift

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
