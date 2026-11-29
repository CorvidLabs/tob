---
change: the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one
artifact: testing
---

# Testing

Evidence for REQ-core-36 (the five review findings), from the suite on this
branch (`swift test`: 333 tests, 0 failures; run 2026-11-29 on branch agent-safety-2).

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-36 (F1 name-first shape) | `testAgentNameFirstSeatThenSubcommandParsesToTheStatusSubcommand`, `testAgentNameFirstSendParsesToTheSendSubcommand`, `testAgentNameFirstStopParsesToTheStopSubcommand`, `testAgentNameFirstDoQuestParsesToTheDoQuestSubcommand`, `testAgentVerbFirstDrivingFormsAreRefusedWithTheDocumentedUsageLine` (TobCommandTests) | pass |
| REQ-core-36 (F2 one tob-owned lookup, no hijack) | `testHandLaunchedTemplateTerminalIsNotTheSeatsSession`, `testSeatWithoutLiveSessionHasNone`, `testSharedTemplateSeatsAreDistinctSessions` (AgentCommandHarnessTests) | pass |
| REQ-core-36 (F3 verdict = reply to the convening turn) | `testVerdictSettledRefusesBlockedNoTurnUnobservedAndErrorOutcomes`, `testVerdictKeyNormalizesTheFirstLineOfAReply`, `testCouncilFanoutConvenesTwoAdvisorSeatsWritesVerdictFilesAndCollectsReplies` (AgentPartyCouncilTests) | pass |
| REQ-core-36 (F4 roster-first on a fresh machine) | `testAgentStatusOnAFreshMachineRendersTheRosterAndExitsZero` (CharacterTests) | pass |
| REQ-core-36 (F5 panel verifies the ledger honestly) | `testAgentStatusPanelMarkerReflectsLedgerVerifyResult` (CharacterTests) | pass |
