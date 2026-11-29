# Lesson bundle: xp-sources-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Xp-sources-1
- **Kind**: Feature
- **Specs**: core, quest
- **Paths**: README.md, CHANGELOG.md, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/Council.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HarnessSessionStore.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Party.swift, Sources/TobKit/Quest.swift, Sources/TobKit/SeatsConfig.swift, Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentCommandHarnessTests.swift, Tests/TobKitTests/AgentPartyCouncilTests.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/EvidenceLedgerTests.swift, Tests/TobKitTests/HarnessFakeHcTests.swift, Tests/TobKitTests/QuestTests.swift, Tests/TobKitTests/TobCommandTests.swift, specs/core/core.spec.md, specs/quest/quest.spec.md
- **Acceptance**: Tob writes ledger rows itself at the moment it witnesses an event (no human/agent-invoked add): SOURCE 1 settled agent turns — when tob agent <name> do quest <id> ends in a settled done, tob records a completion row for that seat and that quest (work_item = the quest id); SOURCE 2 quest/subquest done — Leif's confirmed witnessed-turn rule: a completion pays only when tob witnessed that seat's settled turn on that quest; a bare tob quest sub-done with no witnessed turn records a 0-XP unwitnessed row (kind completion, value 0, plainly marked unwitnessed in panel + list); SOURCE 3 review verdicts — tob pays the reviewer seat when it witnessed a settled review turn on work by a DIFFERENT seat (the poll/record says which turn reviewed what: the review turn's work_item names the reviewed seat + artifact); a seat reviewing its own work earns nothing; SOURCE 4 CI results — tob shells out to the ALREADY-AUTHENTICATED gh CLI (gh run list / gh api checks, no new token, no secret printed) to read green check runs for the repo head; tests added and green pay the authoring seat; if gh is unavailable or unauthenticated the source is honestly n/a, never invented. XP stays display-only; one award per (beneficiary, kind, work item); a stat with no evidence prints n/a; award sizes stay fixed in the binary. The unwitnessed-0-XP rows and witnessed rows are distinguishable in tob ledger list and the panel.

## Evidence

- Verification commit: `f1f9ca921d97c7118dea7c4e4572e938cc495dac`
- Base commit: `ba8b0abf43a23afa08869186555f62a5cc23de6a`
- Verified by: `specsync check --spec core --spec quest`

## From the change's context.md

# Context

Leif's interview decisions 2026-11-28 (recorded verbatim in the q-20 log):
witnessed-turn rule CONFIRMED for source 2; CI evidence shells out to the
already-authenticated gh CLI ("Can't we just use gh or just git?? Otherwise
maybe ci levels and exp will happen later") — no new token, no secret printed;
if gh does not fit, source 4 defers. Next track: XP sources (sources 1-3).
Frozen commands unfroze after the supervised demo passed (send exit 0 settled,
poll 1 verdict + honest timeout).

## From the change's design.md

# Design

- EvidenceLedger gains tob-side record calls: recordCompletion(seat:workItem:
  claim:evidence:), recordUnwitnessed(seat:workItem:), recordReviewVerdict(
  reviewer:reviewedSeat:workItem:evidence:) — each appends under the flock with
  kind + fixed award values; the witness is tob/<version>.
- Witnessed-turn lookup: the durable session store records the settled turn per
  session; the ledger row's work_item (quest id) + actor (seat) is the join key.
- Review mapping: the poll's verdict record carries reviewer seat + the
  reviewed work item (the convening message names it); self-review (reviewer ==
  reviewed) records nothing.
- CI: `gh run list --repo <origin> --limit N --json ...` parsed leniently;
  no token configuration, no secret output; failures = n/a.

## From the change's testing.md

# Testing

Fake-hc drives the real settle paths; ledger assertions read rows back.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-39 | Sources 1+2: settled do-quest pays once (work_item dedup); bare sub-done no-witness records 0 XP unwitnessed; witnessed-then-sub-done pays 40 once; double-done never double-pays (commit a52db6f, suite 338/0). Source 3: self-review records NO row; cross-seat verdict appends the reviewer row (work_item review:<seat>:<artifact>) + review award; ledger errors surface honestly. Source 4: fake gh parses leniently, greens-only pay, non-green/missing-head nil, ci-sync honest n/a without gh, pays once. Panel/ledger list mark unwitnessed rows. |

## Where these lessons go

- `specs/core/context.md`
- `specs/quest/context.md`
