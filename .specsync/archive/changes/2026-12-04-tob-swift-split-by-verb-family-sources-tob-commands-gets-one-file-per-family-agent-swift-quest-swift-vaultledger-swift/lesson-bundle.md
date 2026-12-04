# Lesson bundle: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob.swift split by verb family: Sources/tob/Commands/ gets one file per family (Agent.swift, Quest.swift, VaultLedger.swift, ImageVoice.swift, Omlx.swift, Harness.swift, Dashboard.swift), Tob.swift keeps the root command + core verbs under the 800-line ceiling; its KNOWN_BREACHES allowlist entry dies
- **Kind**: Refactor
- **Specs**: core
- **Paths**: specs/core/core.spec.md, Sources/tob/Tob.swift, Sources/tob/Commands/Agent.swift, Sources/tob/Commands/AgentStatus.swift, Sources/tob/Commands/Quest.swift, Sources/tob/Commands/VaultLedger.swift, Sources/tob/Commands/ImageVoice.swift, Sources/tob/Commands/Omlx.swift, Sources/tob/Commands/Harness.swift, Sources/tob/Commands/Dashboard.swift, Sources/tob/Commands/Show.swift, docs/DEVELOPERS.md, tools/lint_limits.py, herdr-templates/astra-advisor.md, herdr-templates/glm53-orchestrator.md, herdr-templates/qwen38-checker.md, herdr-templates/qwen38-reviewer.md, herdr-templates/qwen38-worker.md, herdr-templates/qwen38-writer.md, herdr-templates/tob-live-smoke.md
- **Acceptance**: Tob.swift under 800 (746) with its KNOWN_BREACHES entry deleted; nine Commands/ files each under 800; lint exit 0; FULL recursive help tree byte-identical pre/post; swift test 484/0 twice; rune and herdr live legs 7/7 post-split; the qwen38-* template model-pointer swap (Leif's 2026-12-04 qwen4 order) rides this PR as its own commit.

## Evidence

- Verification commit: `3ea411b0effe68f8297831be47f2182027056b62`
- Base commit: `d063a2d0ed362413bef1122060e0e8616bec86e6`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

PR #75 landed the lint gate with five allowlisted breaches; this change kills
the largest (Tob.swift, 3,674 lines). The split is pure code motion so the
surface stays identical; REQ-ci-2's removable-entry warning will fire once the
entry is deleted and the file is small — the entry dies in the same change.

## From the change's design.md

# Design

## Shape

Sources/tob/Commands/ gains seven files, each owning one verb family moved
verbatim from Tob.swift:

| File | Structs (by family) |
|------|--------------------|
| Commands/Agent.swift | Agent, AgentStatus, Party, PartyCast, AgentSend, AgentStop, AgentDo, AgentDoQuest, AgentParty, AgentCouncil + their private helpers |
| Commands/Quest.swift | QuestCommand, QuestNew, QuestSide, QuestSub, QuestList, QuestHandoff, QuestLoop, QuestLog, QuestDone, QuestSubDone, QuestBlock |
| Commands/VaultLedger.swift | VaultCommand, VaultInit, VaultAdd, VaultNew, VaultFind, VaultLs, VaultIndex, VaultSyncCommand, VaultPushCommand, VaultRead, VaultPath, Ledger, LedgerVerify, LedgerList, LedgerCISync |
| Commands/ImageVoice.swift | Image, GenerateImage, ListModels, Voice, Speak, ListVoices, DownloadVoices, GenerateVoice |
| Commands/Omlx.swift | Omlx, OmlxStatus |
| Commands/Harness.swift | Hc, Harness, HarnessRun, SeatCommand, SeatList, SeatShow |
| Commands/Dashboard.swift | Dashboard, DashboardRun, DashboardOpen |

Tob.swift keeps the root command plus the core verbs (Env, Doctor, State, Log,
Projects, Status, Context, Show, Remember, Recall, ListDomains, Guide) and any
shared helpers those verbs use, landing under 800 lines.

## Rules

- Pure code motion: struct bodies byte-identical; only `private` widened to
  `internal` where a moved helper is referenced from another file, and imports
  adjusted.
- No registration-order change: Tob's `@SubCommandGroup`/`@OptionGroup`
  declarations stay in Tob.swift in their current order — only the conforming
  structs move.
- The tools/lint_limits.py allowlist entry for Tob.swift is deleted in the same
  change (REQ-ci-2's removable-entry warning would otherwise fire forever).
## Amendment (implementation, 2026-12-04)

Two deviations from the table, both still pure code motion, disclosed here:

- Commands/AgentStatus.swift - AgentStatus (395 lines: the per-seat status +
  character scorecard panel) and CharacterScorecardGroup moved out of
  Agent.swift so both Agent.swift (545) and AgentStatus.swift stay under the
  ceiling.
- Commands/Show.swift - the Show verb (136 lines) moved out of Tob.swift so
  the root lands at 746 lines.
- QuestAwardRecorder moved from Agent.swift to Quest.swift (quest semantics;
  both families use it).

## From the change's testing.md

# Testing

- swift build 0; full swift test twice with zero failures.
- python3 tools/lint_limits.py exit 0, no Tob.swift lines.
- Surface check: build the pre-split binary from main, save
  OVERVIEW: Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM).

TOB's value-add layer: durable cross-project memory (context), a workspace
dashboard (status/doctor), local image and voice, and an environment
snapshot. `tob hc` forwards to Herdr Core (`hc`) unchanged. chough,
specsync, and hi are not forwarded — run those binaries directly.
TobKit links AppState, Scribe and Plugin (local Swift packages).

USAGE: tob <subcommand>

OPTIONS:
  --version               Show the version.
  -h, --help              Show help information.

SUBCOMMANDS:
  env                     Print this machine's local tooling environment
                          summary.
  projects                List known local projects on this Mac (the workspace
                          TOB can reach into).
  status                  Workspace dashboard — chough + specsync status across
                          known projects.
  doctor                  Run `chough status` and `specsync check` together in
                          one combined report.
  vault                   The one agent vault: agents/ holds agent notes,
                          people/ holds human notes.
  state                   Confirm AppState is wired into the `tob` toolkit.
  log                     Emit a few log lines through Scribe (TobKit's logger).
  context                 TOB's cross-project briefing and durable memory (by
                          domain).
  quest                   Tob quests: one goal per quest, side quests beside
                          it, and subquests that let one agent reset its
                          context and resume.
  guide                   Copy-pasteable reference for chough, specsync, hi,
                          and the model orchestra.
  image                   Local image generation on this Mac.
  voice                   Local text-to-speech on this Mac.
  hc                      Forward arguments to Herdr Core (`hc`).
  harness                 Drive agent harnesses through the conductor-facing
                          harness trait (Herdr Core backend here).
  seat                    Seats: agent runtime + model + provider + harness
                          bindings from the user config.
  omlx                    Local oMLX model server status (server, memory,
                          models, usage, live, SSD cache).
  dashboard               A live, one-screen HTML status page (oMLX, agents,
                          downloads, tests), rebuilt every minute.
  agent                   Seated agent driving (name-first: tob agent <name>
                          status | send | stop | do quest) and the character
                          panel roster (tob agent status).
  council                 Convene an advisor poll: fan the message out to
                          advisor seats in turn, collect verdicts.
  party                   Parties: cast a party and write the pinned party file.
  ledger                  The evidence ledger: append-only hash-chained
                          award/evidence events.
  onboard                 Take a fresh Apple Silicon Mac with a local model
                          server to a verified seated party in under five
                          minutes.

  See 'tob help <subcommand>' for detailed help. + every subcommand's --help; diff against the post-split
  binary's identical invocation — byte-identical.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-46 | Tob.swift 3,674 → 746 lines; nine Commands/ files all ≤ 800 (Agent 545, AgentStatus 399, Quest 375, VaultLedger 468, ImageVoice 493, Omlx 186, Harness 235, Dashboard 138, Show 136); lint exit 0 with the Tob.swift entry deleted and no removable warning; FULL recursive help tree byte-identical pre/post (worktree build of main vs split build; /tmp/hpre diff /tmp/hpost empty); swift test 484/0 twice; rune live leg 7/7 and herdr leg 7/7 post-split (Qwen4-backed smoke seats). |

## Where these lessons go

- `specs/core/context.md`
