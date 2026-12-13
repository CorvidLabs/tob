---
kind: session
id: 2026-12-13-tob18-dashboard-quests-card
aliases: [tob18-dashboard-quests-card]
objective: "q-18-4: the dashboard's quests card renders the quest ledger through the board renderer's vocabulary (TOB-18) — same glyph+label/status mapping as quest list and the agent surfaces, HTML-escaped, absent when no quests; delivers q-16-1's quests card piece too"
stage: done
stage_status: archived
iteration: 1
native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
criteria: [TOB-18]
observations: [2026-12-13-tc-dashboard-quests-card]
closed: 2026-12-13
outcome: done
---
# q-18-4: the dashboard's quests card renders the quest ledger through the board renderer's vocabulary (TOB-18) — same glyph+label/status mapping as quest list and the agent surfaces, HTML-escaped, absent when no quests; delivers q-16-1's quests card piece too

## Goal

q-18-4: the dashboard's quests card renders the quest ledger through the board renderer's vocabulary (TOB-18) — same glyph+label/status mapping as quest list and the agent surfaces, HTML-escaped, absent when no quests; delivers q-16-1's quests card piece too

## Where it stands

- Red-first pins: 5 pins in Tests/TobKitTests/DashboardTests.swift; red evidence = swift test exit 1, 43 compile errors on the three missing APIs before implementation
- Implementation: Sources/TobKit/DashboardQuests.swift (collect reads via Quest.questsRoot/listQuests/subs — same root resolution as tob quest list, no re-parse; card renders BoardRenderer output through esc()); Dashboard.swift wiring 2 added lines (797→799 of 800); BoardRenderer untouched, still pure
- Checks: swift test 816 tests / 0 failures / 1 skipped exit 0 (DashboardTests 37→42); lint_limits + fledge run lint clean exit 0; three real tob dashboard run --once renders (fixture/empty/missing TOB_QUESTS) all exit 0, fixture board byte-identical to tob quest list
- Evidence rows written to the change's tasks.md and testing.md

## Decisions and why

- 0xLeif decided "Scope approval (definition approval) for q-18-4's SpecSync change: REQ-dashboard-6 — the dashboard's Quests card renders the quest ledger through the shared board vocabulary (glyph+label matching tob quest list byte-identically, absent when empty, esc()-escaped, page otherwise unchanged). Review round 1: no blocking code defect; record findings fixed (affected_paths committed, trailing newline, case bound — runs after materialization). glm53 second family in flight.": "I approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~03:00 local — 'I approve' to the scope-approval screen for REQ-dashboard-6 (dashboard Quests card through the shared board vocabulary; byte-identical to quest list, absent when empty, escaped; qwen4 no-code-defect + glm53 no-code-defect reviews cited); relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob18-dashboard-quests-card); a relayed claim, not authenticated; ran specsync change approve the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and as 0xLeif
- 0xLeif decided "Implementation review (accept gate) for q-18-4: the dashboard's Quests card through the shared board vocabulary (REQ-dashboard-6). Scope approved (recorded); review chain: qwen4 no-code-defect (records fixed), glm53 no-code-defect; case TC-dashboard-quests-card green; verification committed stable. PR after ship.": "Yes continue working overnight and monitoring and keeping us safe and checking all the repos for CorvidLabs" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~03:10 local — 'Yes' to the accept-gate screen for q-18-4 (REQ-dashboard-6), then his standing overnight instruction quoted verbatim; relayed by the GLM orchestrator seat); recorded by pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob18-dashboard-quests-card); a relayed claim, not authenticated; ran specsync change review the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and as 0xLeif with verdict pass

## What was verified

- Ran swift test --filter DashboardTests for TC-dashboard-quests-card: passed (exit 0). - 7b6c91946d17; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-13-tc-dashboard-quests-card

## Bugs

None.

## Open threads

## Timeline

- 2026-12-13T03:13:22Z · start · intent → intent · q-18-4: the dashboard's quests card renders the quest ledger through the board renderer's vocabulary (TOB-18) — same glyph+label/status mapping as quest list and the agent surfaces, HTML-escaped, absent when no quests; delivers q-16-1's quests card piece too ^t-898ba1
  - revision: 1a6c073d269811121908283d0f7f1578e97158a7
  - by: unknown agent (hc t1t7)
- 2026-12-13T04:10:37Z · gate-opened · intent → intent · Scope approval (definition approval) for q-18-4's SpecSync change: REQ-dashboard-6 — the dashboard's Quests card renders the quest ledger through the shared board vocabulary (glyph+label matching tob quest list byte-identically, absent when empty, esc()-escaped, page otherwise unchanged). Review round 1: no blocking code defect; record findings fixed (affected_paths committed, trailing newline, case bound — runs after materialization). glm53 second family in flight. ^t-8762c7
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: bb4943a5703b0d316a7ff823ee2443f8ef73b0a3
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:00Z · direct-native-write · intent → intent · the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-90bb64
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: bb4943a5703b0d316a7ff823ee2443f8ef73b0a3
  - direct_write:
    - change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:00Z · direct-native-write · intent → intent · the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-7985ed
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: bb4943a5703b0d316a7ff823ee2443f8ef73b0a3
  - direct_write:
    - change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:00Z · gate-closed · intent → intent · Scope approval (definition approval) for q-18-4's SpecSync change: REQ-dashboard-6 — the dashboard's Quests card renders the quest ledger through the shared board vocabulary (glyph+label matching tob quest list byte-identically, absent when empty, esc()-escaped, page otherwise unchanged). Review round 1: no blocking code defect; record findings fixed (affected_paths committed, trailing newline, case bound — runs after materialization). glm53 second family in flight. ^t-b4a202
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: bb4943a5703b0d316a7ff823ee2443f8ef73b0a3
  - relayed_by:
    - decided_by: leif
    - words: I approve
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~03:00 local — 'I approve' to the scope-approval screen for REQ-dashboard-6 (dashboard Quests card through the shared board vocabulary; byte-identical to quest list, absent when empty, escaped; qwen4 no-code-defect + glm53 no-code-defect reviews cited); relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob18-dashboard-quests-card)
    - summary_digest: c5f9b88a0b346ade971bfede97a39c4e2e273a802c2663c505b67cf85587c5bd
    - list: 5c865c5cc06b
    - native: specsync change approve the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:19Z · direct-native-write · intent → intent · the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-b74a3e
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - direct_write:
    - change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:19Z · advance · intent → design · scope gate closed on Leif's I approve ^t-bb544e
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:19Z · advance · design → plan · scope gate closed on Leif's I approve ^t-833ebb
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:19Z · advance · plan → build · scope gate closed on Leif's I approve ^t-3191b1
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - gate: native:verifying
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:20Z · advance · build → test · implementation verified 816/0; case runs green post-materialization ^t-ab6d63
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - gate: native:verifying
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:21Z · advance · test → accept · review chain: qwen4 records-BLOCK -> fixed; glm53 no code defect; case bound and passing ^t-a7ad84
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - gate: native:verifying
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:17:25Z · gate-opened · accept → accept · Implementation review (accept gate) for q-18-4: the dashboard's Quests card through the shared board vocabulary (REQ-dashboard-6). Scope approved (recorded); review chain: qwen4 no-code-defect (records fixed), glm53 no-code-defect; case TC-dashboard-quests-card green; verification committed stable. PR after ship. ^t-2a150d
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
  - holds: accept
  - drives: review
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:20:06Z · gate-closed · accept → accept · Implementation review (accept gate) for q-18-4: the dashboard's Quests card through the shared board vocabulary (REQ-dashboard-6). Scope approved (recorded); review chain: qwen4 no-code-defect (records fixed), glm53 no-code-defect; case TC-dashboard-quests-card green; verification committed stable. PR after ship. ^t-1aeb69
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - revision: cdc8f5b9d03edcd76d0a845eb2e2bcf7524073bd
  - relayed_by:
    - decided_by: leif
    - words: Yes continue working overnight and monitoring and keeping us safe and checking all the repos for CorvidLabs
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-13 ~03:10 local — 'Yes' to the accept-gate screen for q-18-4 (REQ-dashboard-6), then his standing overnight instruction quoted verbatim; relayed by the GLM orchestrator seat
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, session 2026-12-13-tob18-dashboard-quests-card)
    - summary_digest: bdf0cb6c7580758768ee5bbaa598b1e54bc5f060ce7ed91fddc40df8cd123f08
    - list: adaf749bb065
    - native: specsync change review the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-13T05:20:07Z · advance · accept → done · native:archived ^t-08fd54
  - native_change: the-dashboard-s-quests-card-renders-the-quest-ledger-through-the-board-renderer-s-vocabulary-the-same-status-glyphs-and
  - gate: native:archived
  - revision: cdc8f5b9d03edcd76d0a845eb2e2bcf7524073bd
  - by: unknown agent (hc t1t7)

Closed 2026-12-13: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-13-tc-dashboard-quests-card
    claim: "Ran swift test --filter DashboardTests for TC-dashboard-quests-card: passed (exit 0)."
    result: passed
    command: swift test --filter DashboardTests
    revision: e1a3950c0595095bd54dc3c74e15dc50361bc9e4
    environment: local
    content: ef3287cb5be5b875e3667f04dfead2cb8699981246e6d3c45d79491300bcb5a6
    fingerprint: sha256:7b6c91946d177c765113d024c57cb72e7aff9f03f407e1aab1fd27020c227603
    case: TC-dashboard-quests-card
    case_digest: e4804a7e6f022ad03c2aeadab5bac06895c13f0b6911744fc700dbe48e357e14
    criteria: TOB-18
    requirements: REQ-dashboard-6
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-13T05:17:18Z
    duration_seconds: 4
    actor: unknown agent (hc t1t7)
```
