---
module: core
version: 1
status: draft
files:
  - Sources/tob/Tob.swift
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
  - Sources/tob/Commands/VaultLedger.swift
  - Sources/tob/Commands/ImageVoice.swift
  - Sources/tob/Commands/Omlx.swift
  - Sources/tob/Commands/Harness.swift
  - Sources/tob/Commands/Dashboard.swift
  - Sources/tob/Commands/Show.swift
  - Sources/tob/Onboard.swift
  - Sources/tob/Surface.swift
  - Sources/TobKit/RuneHarness.swift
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

Core owns the tob command surface that is not another module's contract: the
verbs registered in `Sources/tob/Tob.swift` (env, projects, quest, guide,
status, doctor, hc, agent, harness, ledger, vault entry points) and the
TobKit helpers behind them. Inputs are CLI arguments, the seats config, and
local files; outputs are plain, non-interactive stdout with non-zero exits on
failure (TOB-2, TOB-6). Ownership boundaries: each other module (omlx,
dashboard, image, pi, quest, vault, package, daemon, ci) describes its own
commands; this spec describes the shared core only.

## Public API

### Exported Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|

### Exported Types

| Type | Description |
|------|-------------|

## Invariants

1. No core command prompts interactively; agents run them from a shell (TOB-2).
2. No core command prints a secret; key material never reaches stdout, logs, or written files (TOB-4).
3. Failures exit non-zero with a plain message naming what to do next (TOB-6).
4. Quest record writes are atomic (temp file, rename) and multi-record operations hold an exclusive lock under `TOB_QUESTS`.

## Behavioral Examples

### Scenario: A shell agent runs a quest command

- **Given** a quest record under `TOB_QUESTS`
- **When** `tob quest sub <id> "goal" --worker deepseek` runs
- **Then** the subquest is stored with worker `deepseek`, exit 0, and no other quest file changes

### Scenario: A failing invocation

- **Given** an unknown quest id
- **When** `tob quest handoff nope` runs
- **Then** it exits non-zero with a plain message naming the unknown id

## Error Cases

| Condition | Behavior |
|-----------|----------|
| Unknown subcommand or id | Non-zero exit with a plain message (TOB-6) |
| Empty quest goal | Non-zero exit, no record created |
| Missing config file | Plain refusal naming the missing path |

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
| 2026-12-06 | pi-t14z | Seat references renamed to DeepSeek/Qwen4 in REQ-core-2/9/18 (PR #99). |
