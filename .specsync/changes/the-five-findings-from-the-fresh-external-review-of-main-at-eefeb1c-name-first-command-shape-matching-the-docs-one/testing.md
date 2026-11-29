---
change: the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one
artifact: testing
---

# Testing

Evidence for REQ-core-36 (the five review findings), from the suite on this
branch (352 tests, 0 failures; run 2026-11-29 during the live-suite-1 work
which carries this branch's code).

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-36 (F1 name-first shape) | `testAgentNameFirstSeatThenSubcommandParsesToTheStatusSubcommand`, `testAgentNameFirstSendParsesToTheSendSubcommand`, `testAgentNameFirstStopParsesToTheStopSubcommand`, `testAgentNameFirstDoQuestParsesToTheDoQuestSubcommand`, `testAgentVerbFirstDrivingFormsAreRefusedWithTheDocumentedUsageLine` (TobCommandTests) | pass |
| REQ-core-36 (F2 one tob-owned lookup, no hijack) | `testHandLaunchedTemplateTerminalIsNotTheSeatsSession`, `testSeatWithoutLiveSessionHasNone`, `testSharedTemplateSeatsAreDistinctSessions` (AgentCommandHarnessTests) | pass |
| REQ-core-36 (F3 verdict = reply to the convening turn) | `testVerdictSettledRefusesBlockedNoTurnUnobservedAndErrorOutcomes`, `testVerdictKeyNormalizesTheFirstLineOfAReply`, `testCouncilFanoutConvenesTwoAdvisorSeatsWritesVerdictFilesAndCollectsReplies` (AgentPartyCouncilTests) | pass |
| REQ-core-36 (F4 roster-first on a fresh machine) | `testAgentStatusOnAFreshMachineRendersTheRosterAndExitsZero` (CharacterTests) | pass |
| REQ-core-36 (F5 panel verifies the ledger honestly) | `testAgentStatusPanelMarkerReflectsLedgerVerifyResult`, `testAgentStatusTamperedLedgerKeepsRowsVisibleWithUnverifiedMarker` (CharacterTests) | pass |

## How it was run

`swift test` on branch live-suite-1 (which contains this change's code):
Executed 352 tests, with 0 failures. Also exercised live by the acceptance
suite run 8 (all nine steps PASS) — the name-first driving forms, scoped stop
and the honest verdict path ran against real hc sessions.
