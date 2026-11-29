# Lesson bundle: the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The five findings from the fresh external review of main at eefeb1c: name-first command shape matching the docs; one session-lookup function for the poll (no template-name adoption); poll verdict = the reply to this turn; roster-first agent status on a fresh machine; panel verifies the ledger and docs call the head file a tripwire
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/tob/Tob.swift, Sources/TobKit/Council.swift, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/Harness.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/Character.swift, README.md
- **Acceptance**: F1 NAME-FIRST SHAPE: the documented shape parses: 'tob agent <name> send <text>', 'tob agent <name> stop', 'tob agent <name> do quest <id>', 'tob agent <name> status' all work with a test invoking each name-first; the verb-first forms are refused with a usage line naming the documented shape; the README/help show one shape only. F2 ONE LOOKUP: the poll resolves a seat's session through ONE function that matches the tob-owned spawn name (tob-<seat>) and never a template name; a hand-launched terminal with a colliding template is not adopted (test); a seat without its tob- session is spawned, never hijacked (test). F3 VERDICT EXTRACTION: a poll verdict is the reply to THIS convening turn, not the first line of the whole transcript (test with a transcript whose first line is not the verdict); a session whose reply turn cannot be identified honestly reports no verdict. F4 ROSTER FIRST: on a fresh machine (empty HOME, no default scorecard, no ledger), 'tob agent status' prints the roster and exits 0; the default scorecard is loaded only after the roster resolves and a missing one is an empty state, not an error (test with isolated HOME). F5 PANEL VERIFIES: the panel runs the same verify the ledger command runs and shows an honest unverified/verified marker; the README and help describe the head file as a tripwire beside the ledger (same access), never as an anchor an agent cannot rewrite. EVERY fix carries the real command and its real output from a real backend in the PR description.

## Evidence

- Verification commit: `51ed5e1c28b6899b5830bf5605bc5bdfb13512ae`
- Base commit: `eefeb1c1e83c68d34d7d09c120c145dfef432a07`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Ucontext

(completed by the assigned worker)

## From the change's design.md

# Design

(completed by the assigned worker)

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
