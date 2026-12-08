---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
artifact: design
---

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
