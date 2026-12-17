---
kind: session
id: 2026-12-16-q-14-2-native-verbs
aliases: [q-14-2-native-verbs]
objective: "q-14-2 (criterion TOB-15): implement the tob-native verbs that let the raw hc passthrough be removed, per the q-14-1 hc-capability inventory plan steps 1-4: (1) agent read/wait/interrupt + agents --json --all with addresses, (2) agent send --address report channel, (3) task run|read|wait|stop|rm family over the Harness trait honoring max_live and GitWriterGuard, (4) XP hooks for task-run/task-stop/agent-interrupt/agent-rm plus usage:harness-run:<seat>. Leif's decisions 2026-12-16: hc attach stays human-only, trust dialogs/keys stay on hc, harness-run XP YES, family name 'task', put/label/events/keep deferred. Worker builds on feat/tob-native-verbs; gates and ship stay with the human/orchestrator."
stage: done
stage_status: archived
iteration: 1
native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
criteria: [TOB-15, TOB-10, TOB-12]
requirements: [REQ-core-56, REQ-core-62, REQ-core-41, REQ-core-24, REQ-core-29]
cases:
  - TC-core-task-bg-writer-hold
  - TC-core-task-cap-before-guard
  - TC-core-agent-idle-wait-done
  - TC-core-task-not-found-plain-refusal
  - TC-core-native-verbs-xp-keys
files:
  - Sources/TobKit/GitWriterGuard.swift
  - Sources/tob/Commands/Task.swift
  - Tests/TobKitTests/NativeVerbsTests.swift
  - changelog.d/2026-12-16-q-14-2-native-verbs.md
  - .specsync/changes/tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel/deltas/core.md
  - .chough/cases/core.native-verbs.cases.toml
observations:
  - 2026-12-17-tc-core-task-bg-writer-hold
  - 2026-12-17-tc-core-task-cap-before-guard
  - 2026-12-17-tc-core-agent-idle-wait-done
  - 2026-12-17-tc-core-task-not-found-plain-refusal
  - 2026-12-17-tc-core-native-verbs-xp-keys
  - 2026-12-17-tc-core-task-bg-writer-hold-8128d1
  - 2026-12-17-tc-core-task-cap-before-guard-071ff1
  - 2026-12-17-tc-core-agent-idle-wait-done-03bac3
  - 2026-12-17-tc-core-task-not-found-plain-refusal-8463d3
  - 2026-12-17-tc-core-native-verbs-xp-keys-44076e
  - 2026-12-17-tc-core-task-bg-writer-hold-48e5cc
  - 2026-12-17-tc-core-task-cap-before-guard-b1e20b
  - 2026-12-17-tc-core-agent-idle-wait-done-5248a9
  - 2026-12-17-tc-core-task-not-found-plain-refusal-202b7d
  - 2026-12-17-tc-core-native-verbs-xp-keys-7d35dd
  - 2026-12-17-tc-core-task-bg-writer-hold-d70f7b
  - 2026-12-17-tc-core-task-cap-before-guard-f0c99b
  - 2026-12-17-tc-core-agent-idle-wait-done-8bf30c
  - 2026-12-17-tc-core-task-not-found-plain-refusal-f74a15
  - 2026-12-17-tc-core-native-verbs-xp-keys-d6d8bf
closed: 2026-12-17
outcome: done
---
# q-14-2 (criterion TOB-15): implement the tob-native verbs that let the raw hc passthrough be removed, per the q-14-1 hc-capability inventory plan steps 1-4: (1) agent read/wait/interrupt + agents --json --all with addresses, (2) agent send --address report channel, (3) task run|read|wait|stop|rm family over the Harness trait honoring max_live and GitWriterGuard, (4) XP hooks for task-run/task-stop/agent-interrupt/agent-rm plus usage:harness-run:<seat>. Leif's decisions 2026-12-16: hc attach stays human-only, trust dialogs/keys stay on hc, harness-run XP YES, family name 'task', put/label/events/keep deferred. Worker builds on feat/tob-native-verbs; gates and ship stay with the human/orchestrator.

## Goal

q-14-2 (criterion TOB-15): implement the tob-native verbs that let the raw hc passthrough be removed, per the q-14-1 hc-capability inventory plan steps 1-4: (1) agent read/wait/interrupt + agents --json --all with addresses, (2) agent send --address report channel, (3) task run|read|wait|stop|rm family over the Harness trait honoring max_live and GitWriterGuard, (4) XP hooks for task-run/task-stop/agent-interrupt/agent-rm plus usage:harness-run:<seat>. Leif's decisions 2026-12-16: hc attach stays human-only, trust dialogs/keys stay on hc, harness-run XP YES, family name 'task', put/label/events/keep deferred. Worker builds on feat/tob-native-verbs; gates and ship stay with the human/orchestrator.

## Where it stands

- F1: session-scoped writer hold in GitWriterGuard + Task.swift claim/dispose; concurrent --bg refusal test; doc claim kept true
- F3: task rm pays XP (parity with agent rm)
- F4: session-level idle settle maps to .done (agent + task), red-checked
- F5: hc not_found refuses plainly on task and agent session verbs
- F6: trailing newlines on the four files
- F7: agents --json encode failure is a plain stderr refusal, never {}
- F8: named test gaps closed (cap headroom, cap-before-guard, rune addressed send, agents --json both sources, concurrent bg, fg-timeout hold+prune)
- NativeVerbsTests 40 tests green (was 29); swift test 895 tests 0 failures; fledge run lint clean
- change created+scoped to 15 declared paths; interview answered; deltas/core.md (REQ-core-63/64 added, REQ-core-56/62 modified, originals preserved verbatim); ready check: nothing missing; cases check valid (5 cases)
- 5 cases green via chough cases run --environment local (observations recorded in this session)
- specsync check --strict matches the review's recorded baseline: exit 1, 67 warnings (ci jobs.linux export + draft-spec scaffolds), none new; core.spec.md frontmatter valid
- committed d5f64e8 on feat/tob-native-verbs (22 files, +1397/-108); working tree clean; stopped before the human scope approval by design
- G1-G7 fixed in the working tree: session holds exempt from the elapsed-time backstop (G1); prune only positively-settled holds, blocked/idle keep them (G2); the hold rides onto the session at spawn with spawn rollback on record-write failure (G3); slug-collision prune/relabel guard (G4); not_found pins for agent wait/interrupt/rm (G5); idle-mapping dependency noted in the changelog (G6); trailing newlines on the 10 record files except deltas/core.md, whose approved bytes are authoritative (G7)
- NativeVerbsTests 45/45 (was 40); full suite 900 tests 1 skipped 0 failures; G2 red-checked (old live-only predicate fails the new test); fledge run lint clean; 5 cases green via chough cases run; chough change check --no-commit verified (exit 0)

## Decisions and why

- 0xLeif decided "Approve intent": "Yes" (pi chat session 01a281a3-d99f-7157-9573-996c6a5b4949, Leif's typed reply, 2026-12-16 20:32 America/Denver); recorded by GLM-5.3-Flash-oQ4e-mtp (pi orchestrator); a relayed claim, not authenticated; ran specsync change approve tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel as 0xLeif
- 0xLeif decided "Accept the q-14-2 native verbs implementation (review verdict + ship)": "ok yes continue" (pi chat session 01a281a3-d99f-7157-9573-996c6a5b4949, Leif's typed reply to the review-gate report, 2026-12-16 22:04 America/Denver); recorded by GLM-5.3-Flash-oQ4e-mtp (pi orchestrator); a relayed claim, not authenticated; ran specsync change review tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel as 0xLeif with verdict pass

## What was verified

- 15 earlier runs of the cases below are kept in this story's receipts, not listed here.
- Ran swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses for TC-core-task-bg-writer-hold: passed (exit 0). - a7f218d8cf98; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-17-tc-core-task-bg-writer-hold-d70f7b
- Ran swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard for TC-core-task-cap-before-guard: passed (exit 0). - 329e862da018; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-17-tc-core-task-cap-before-guard-f0c99b
- Ran swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce for TC-core-agent-idle-wait-done: passed (exit 0). - 38172ac0bf96; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-17-tc-core-agent-idle-wait-done-8bf30c
- Ran swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal for TC-core-task-not-found-plain-refusal: passed (exit 0). - 0c273da2e5c7; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-17-tc-core-task-not-found-plain-refusal-f74a15
- Ran swift test --filter testWorkItemKeysTheNewPayingVerbs for TC-core-native-verbs-xp-keys: passed (exit 0). - eeaaef990b01; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-17-tc-core-native-verbs-xp-keys-d6d8bf

## Bugs

None.

## Open threads

- scope approval for change tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel — Leif or the orchestrator records it; the worker never does (resolved: Recorded 2026-12-16 20:32 America/Denver: Leif's typed 'Yes' in pi chat session 01a281a3; gate 'Approve intent' closed with --drives approve, specsync change approve ran as 0xLeif (exit 0).)
- G6 delta note needs a decision: the idle-to-done dependency sentence cannot go into deltas/core.md without re-approving the delta (post-approval drift is byte-exact; even a trailing newline trips it). The changelog carries the note now. If the canonical REQ-core-63 text should carry it too, re-approve the delta with the note (and the trailing newline) — that is a human gate, the worker does not self-approve

## Timeline

- 2026-12-16T16:59:22Z · start · intent → intent · q-14-2 (criterion TOB-15): implement the tob-native verbs that let the raw hc passthrough be removed, per the q-14-1 hc-capability inventory plan steps 1-4: (1) agent read/wait/interrupt + agents --json --all with addresses, (2) agent send --address report channel, (3) task run|read|wait|stop|rm family over the Harness trait honoring max_live and GitWriterGuard, (4) XP hooks for task-run/task-stop/agent-interrupt/agent-rm plus usage:harness-run:<seat>. Leif's decisions 2026-12-16: hc attach stays human-only, trust dialogs/keys stay on hc, harness-run XP YES, family name 'task', put/label/events/keep deferred. Worker builds on feat/tob-native-verbs; gates and ship stay with the human/orchestrator. ^t-1dbe0a
  - revision: 6e17fdb22e75d97128848875a0ca43affcf5ffc9
  - by: unknown agent (hc t242)
- 2026-12-17T03:34:05Z · gate-opened · intent → intent · Approve intent ^t-16613a
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1t7)
- 2026-12-17T03:34:42Z · gate-closed · intent → intent · Approve intent ^t-65564b
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
  - relayed_by:
    - decided_by: leif
    - words: Yes
    - where: pi chat session 01a281a3-d99f-7157-9573-996c6a5b4949, Leif's typed reply, 2026-12-16 20:32 America/Denver
    - recorded_by: GLM-5.3-Flash-oQ4e-mtp (pi orchestrator)
    - native: specsync change approve tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-17T03:34:51Z · advance · intent → design ·  ^t-cd42be
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
  - by: unknown agent (hc t1t7)
- 2026-12-17T03:34:51Z · advance · design → plan ·  ^t-1c079a
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
  - by: unknown agent (hc t1t7)
- 2026-12-17T04:34:29Z · gate-opened · plan → plan · Accept the q-14-2 native verbs implementation (review verdict + ship) ^t-cb68d1
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: 0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb
  - holds: plan
  - drives: review
  - by: unknown agent (hc t1t7)
- 2026-12-17T05:05:10Z · gate-closed · plan → plan · Accept the q-14-2 native verbs implementation (review verdict + ship) ^t-03e1cb
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - revision: 0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb
  - relayed_by:
    - decided_by: leif
    - words: ok yes continue
    - where: pi chat session 01a281a3-d99f-7157-9573-996c6a5b4949, Leif's typed reply to the review-gate report, 2026-12-16 22:04 America/Denver
    - recorded_by: GLM-5.3-Flash-oQ4e-mtp (pi orchestrator)
    - native: specsync change review tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-17T05:05:25Z · advance · plan → build · native:verifying ^t-a12357
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - gate: native:verifying
  - revision: 0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb
  - by: unknown agent (hc t1t7)
- 2026-12-17T05:05:25Z · advance · build → test · native:verifying ^t-fcf398
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - gate: native:verifying
  - revision: 0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb
  - by: unknown agent (hc t1t7)
- 2026-12-17T05:05:25Z · advance · test → accept · native:verifying ^t-b2241a
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - gate: native:verifying
  - revision: 0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb
  - by: unknown agent (hc t1t7)
- 2026-12-17T05:05:48Z · advance · accept → done · native:archived ^t-bd5782
  - native_change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
  - gate: native:archived
  - revision: fd737a4f331c558fc658816727aa66b094f71e9e
  - by: unknown agent (hc t1t7)

Closed 2026-12-17: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-17-tc-core-task-bg-writer-hold
    claim: "Ran swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses for TC-core-task-bg-writer-hold: passed (exit 0)."
    result: passed
    command: swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses
    revision: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:d6f7d047d40341c42e18f2a2daf5c7f8ec7737ee597b422bc1820c6f4e612ce0
    case: TC-core-task-bg-writer-hold
    case_digest: 6865d82575fcfdb392515b6fda3575b56e41102c446479170261dcf4c1204342
    criteria: TOB-15
    requirements: REQ-core-56
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:00:28Z
    duration_seconds: 5
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-cap-before-guard
    claim: "Ran swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard for TC-core-task-cap-before-guard: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard
    revision: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:a129242689d8c7f402f06619d95798800ab67c0e8ce3969a8abd1a83cf739b6b
    case: TC-core-task-cap-before-guard
    case_digest: 5d931feb5eca87175f5a7c90309bac0679ffe3f5db9ab04a04b5386e6105b1c8
    criteria: TOB-12, TOB-15
    requirements: REQ-core-62
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:00:30Z
    duration_seconds: 2
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-agent-idle-wait-done
    claim: "Ran swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce for TC-core-agent-idle-wait-done: passed (exit 0)."
    result: passed
    command: swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce
    revision: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:1fe6effbbb0608d05e1566dc59b7abd2eba5326fb51457fa4ec7274c92a2af14
    case: TC-core-agent-idle-wait-done
    case_digest: 7820f17786411a7497d2de1319f70ec4c3d902ff5ed9572f7e5f01bb4885a1c1
    criteria: TOB-15
    requirements: REQ-core-24
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:00:32Z
    duration_seconds: 1
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-not-found-plain-refusal
    claim: "Ran swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal for TC-core-task-not-found-plain-refusal: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal
    revision: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:fcf898d5ed4b9b3306c312d2b0d21c7797de4fd2173d1d3ee26d96eb29ce1933
    case: TC-core-task-not-found-plain-refusal
    case_digest: 76a1b34ffaf8a6060836b9ab7ba119ccc4416566b1e92826efdfde9c71fd433f
    criteria: TOB-6, TOB-15
    requirements: REQ-core-29
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:00:34Z
    duration_seconds: 1
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-native-verbs-xp-keys
    claim: "Ran swift test --filter testWorkItemKeysTheNewPayingVerbs for TC-core-native-verbs-xp-keys: passed (exit 0)."
    result: passed
    command: swift test --filter testWorkItemKeysTheNewPayingVerbs
    revision: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:30c67e2520afa162b53e29119bb416c6f1bb6c5005934bc57472723113c29715
    case: TC-core-native-verbs-xp-keys
    case_digest: e07edee4a748a4fe098d0c79756b7dfcfef26cc227d3fd9836843af582bfea95
    criteria: TOB-10, TOB-15
    requirements: REQ-core-41
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:00:36Z
    duration_seconds: 1
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-bg-writer-hold-8128d1
    claim: "Ran swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses for TC-core-task-bg-writer-hold: passed (exit 0)."
    result: passed
    command: swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses
    revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:741053bde052177ef7b9d2788b0aff01ac3466129806399ab2cc75fad1a4c93e
    case: TC-core-task-bg-writer-hold
    case_digest: 6865d82575fcfdb392515b6fda3575b56e41102c446479170261dcf4c1204342
    criteria: TOB-15
    requirements: REQ-core-56
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:06:12Z
    duration_seconds: 4
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-task-cap-before-guard-071ff1
    claim: "Ran swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard for TC-core-task-cap-before-guard: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard
    revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:592609d4dfc100f646d9b702f684f23ebd03f20e1fe83f8b24e57f3c32eeb2c9
    case: TC-core-task-cap-before-guard
    case_digest: 5d931feb5eca87175f5a7c90309bac0679ffe3f5db9ab04a04b5386e6105b1c8
    criteria: TOB-12, TOB-15
    requirements: REQ-core-62
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:06:15Z
    duration_seconds: 2
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-agent-idle-wait-done-03bac3
    claim: "Ran swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce for TC-core-agent-idle-wait-done: passed (exit 0)."
    result: passed
    command: swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce
    revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:9c416eef531832821496d35e6ba5f3175a19023fc6ee212ebbc4fd4d510cd72a
    case: TC-core-agent-idle-wait-done
    case_digest: 7820f17786411a7497d2de1319f70ec4c3d902ff5ed9572f7e5f01bb4885a1c1
    criteria: TOB-15
    requirements: REQ-core-24
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:06:17Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-task-not-found-plain-refusal-8463d3
    claim: "Ran swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal for TC-core-task-not-found-plain-refusal: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal
    revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:c503ecfae500624b7c5902525adf228942d87dff1ea80f37707a17a84f0c01bc
    case: TC-core-task-not-found-plain-refusal
    case_digest: 76a1b34ffaf8a6060836b9ab7ba119ccc4416566b1e92826efdfde9c71fd433f
    criteria: TOB-6, TOB-15
    requirements: REQ-core-29
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:06:19Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-native-verbs-xp-keys-44076e
    claim: "Ran swift test --filter testWorkItemKeysTheNewPayingVerbs for TC-core-native-verbs-xp-keys: passed (exit 0)."
    result: passed
    command: swift test --filter testWorkItemKeysTheNewPayingVerbs
    revision: d5f64e857675f3dd10c99e634f9600ed95fa976e
    environment: local
    content: 83b060b9917132a4d8b420e7759e8f89cad9d502de821d4ddd73d4c5719b750e
    fingerprint: sha256:5716fab7be7f7ff7a0a95ef5577cd25df109f620d54d9ea411e2936cad93d16c
    case: TC-core-native-verbs-xp-keys
    case_digest: e07edee4a748a4fe098d0c79756b7dfcfef26cc227d3fd9836843af582bfea95
    criteria: TOB-10, TOB-15
    requirements: REQ-core-41
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T02:06:21Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-task-bg-writer-hold-48e5cc
    claim: "Ran swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses for TC-core-task-bg-writer-hold: passed (exit 0)."
    result: passed
    command: swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses
    revision: c3a97501955309a1dba994b09181e9910ab2d36a
    environment: local
    content: 8dc08564619b9e74213716cebd708ece054e7d914ca4cf315726b0f533164f32
    fingerprint: sha256:502df02c38b654b0e806764c9d503caa48a8612ffdf33d54a9ff69ba42182cd5
    case: TC-core-task-bg-writer-hold
    case_digest: 6865d82575fcfdb392515b6fda3575b56e41102c446479170261dcf4c1204342
    criteria: TOB-15
    requirements: REQ-core-56
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:21:11Z
    duration_seconds: 3
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-cap-before-guard-b1e20b
    claim: "Ran swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard for TC-core-task-cap-before-guard: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard
    revision: c3a97501955309a1dba994b09181e9910ab2d36a
    environment: local
    content: 8dc08564619b9e74213716cebd708ece054e7d914ca4cf315726b0f533164f32
    fingerprint: sha256:be94bad22efbc57b8cfea062cbf1543aead25c60be94ed67554fc706aacf89b5
    case: TC-core-task-cap-before-guard
    case_digest: 5d931feb5eca87175f5a7c90309bac0679ffe3f5db9ab04a04b5386e6105b1c8
    criteria: TOB-12, TOB-15
    requirements: REQ-core-62
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:21:13Z
    duration_seconds: 2
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-agent-idle-wait-done-5248a9
    claim: "Ran swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce for TC-core-agent-idle-wait-done: passed (exit 0)."
    result: passed
    command: swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce
    revision: c3a97501955309a1dba994b09181e9910ab2d36a
    environment: local
    content: 8dc08564619b9e74213716cebd708ece054e7d914ca4cf315726b0f533164f32
    fingerprint: sha256:f12a39c9e457a8cd1d35a538552552fd0d7947d03d78e503db711baa95cce9f0
    case: TC-core-agent-idle-wait-done
    case_digest: 7820f17786411a7497d2de1319f70ec4c3d902ff5ed9572f7e5f01bb4885a1c1
    criteria: TOB-15
    requirements: REQ-core-24
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:21:15Z
    duration_seconds: 2
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-not-found-plain-refusal-202b7d
    claim: "Ran swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal for TC-core-task-not-found-plain-refusal: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal
    revision: c3a97501955309a1dba994b09181e9910ab2d36a
    environment: local
    content: 8dc08564619b9e74213716cebd708ece054e7d914ca4cf315726b0f533164f32
    fingerprint: sha256:ee8acd849ff2be54ec5f3e40023e2dc3b84bfc9ac00fb91a0f499826218fc94f
    case: TC-core-task-not-found-plain-refusal
    case_digest: 76a1b34ffaf8a6060836b9ab7ba119ccc4416566b1e92826efdfde9c71fd433f
    criteria: TOB-6, TOB-15
    requirements: REQ-core-29
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:21:17Z
    duration_seconds: 1
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-native-verbs-xp-keys-7d35dd
    claim: "Ran swift test --filter testWorkItemKeysTheNewPayingVerbs for TC-core-native-verbs-xp-keys: passed (exit 0)."
    result: passed
    command: swift test --filter testWorkItemKeysTheNewPayingVerbs
    revision: c3a97501955309a1dba994b09181e9910ab2d36a
    environment: local
    content: 8dc08564619b9e74213716cebd708ece054e7d914ca4cf315726b0f533164f32
    fingerprint: sha256:b2c473afb35a3b84ada3514d4efb6e3293c892642eeb12e49c3b04422b69f915
    case: TC-core-native-verbs-xp-keys
    case_digest: e07edee4a748a4fe098d0c79756b7dfcfef26cc227d3fd9836843af582bfea95
    criteria: TOB-10, TOB-15
    requirements: REQ-core-41
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:21:19Z
    duration_seconds: 1
    actor: unknown agent (hc t24d)
  - id: 2026-12-17-tc-core-task-bg-writer-hold-d70f7b
    claim: "Ran swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses for TC-core-task-bg-writer-hold: passed (exit 0)."
    result: passed
    command: swift test --filter testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses
    revision: da4cc0612b88533c2909d57565de0973a162f6f6
    environment: local
    content: fd19e3db0f2c6b4ba425a072039fc9568529c0432c8641b3a4dbfb25ffa953ea
    fingerprint: sha256:a7f218d8cf982a4ef1d080a1bbe27b8761ddbbce652365e0e28bee66eb1ff8c8
    case: TC-core-task-bg-writer-hold
    case_digest: 6865d82575fcfdb392515b6fda3575b56e41102c446479170261dcf4c1204342
    criteria: TOB-15
    requirements: REQ-core-56
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:26:35Z
    duration_seconds: 3
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-task-cap-before-guard-f0c99b
    claim: "Ran swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard for TC-core-task-cap-before-guard: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskRunRefusesAtTheCapBeforeTheWriterGuard
    revision: da4cc0612b88533c2909d57565de0973a162f6f6
    environment: local
    content: fd19e3db0f2c6b4ba425a072039fc9568529c0432c8641b3a4dbfb25ffa953ea
    fingerprint: sha256:329e862da01851570b7d8492a5f9fd5b3c527947c68107924e04a9d1578c7569
    case: TC-core-task-cap-before-guard
    case_digest: 5d931feb5eca87175f5a7c90309bac0679ffe3f5db9ab04a04b5386e6105b1c8
    criteria: TOB-12, TOB-15
    requirements: REQ-core-62
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:26:37Z
    duration_seconds: 2
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-agent-idle-wait-done-8bf30c
    claim: "Ran swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce for TC-core-agent-idle-wait-done: passed (exit 0)."
    result: passed
    command: swift test --filter testAgentWaitOnAnIdleSessionAnswersDoneAtOnce
    revision: da4cc0612b88533c2909d57565de0973a162f6f6
    environment: local
    content: fd19e3db0f2c6b4ba425a072039fc9568529c0432c8641b3a4dbfb25ffa953ea
    fingerprint: sha256:38172ac0bf968ec9ec96595c3296d9335ed56f3e81cf74bbfd4bd2d9210e88e2
    case: TC-core-agent-idle-wait-done
    case_digest: 7820f17786411a7497d2de1319f70ec4c3d902ff5ed9572f7e5f01bb4885a1c1
    criteria: TOB-15
    requirements: REQ-core-24
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:26:39Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-task-not-found-plain-refusal-f74a15
    claim: "Ran swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal for TC-core-task-not-found-plain-refusal: passed (exit 0)."
    result: passed
    command: swift test --filter testTaskVerbsMapHcNotFoundToAPlainRefusal
    revision: da4cc0612b88533c2909d57565de0973a162f6f6
    environment: local
    content: fd19e3db0f2c6b4ba425a072039fc9568529c0432c8641b3a4dbfb25ffa953ea
    fingerprint: sha256:0c273da2e5c7e88aeb6cf32d0626d1021b8496265b6425aa462ff393bded8a34
    case: TC-core-task-not-found-plain-refusal
    case_digest: 76a1b34ffaf8a6060836b9ab7ba119ccc4416566b1e92826efdfde9c71fd433f
    criteria: TOB-6, TOB-15
    requirements: REQ-core-29
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:26:41Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
  - id: 2026-12-17-tc-core-native-verbs-xp-keys-d6d8bf
    claim: "Ran swift test --filter testWorkItemKeysTheNewPayingVerbs for TC-core-native-verbs-xp-keys: passed (exit 0)."
    result: passed
    command: swift test --filter testWorkItemKeysTheNewPayingVerbs
    revision: da4cc0612b88533c2909d57565de0973a162f6f6
    environment: local
    content: fd19e3db0f2c6b4ba425a072039fc9568529c0432c8641b3a4dbfb25ffa953ea
    fingerprint: sha256:eeaaef990b01d75518b41de3f2e11add1e407f5bbb641cabfc9e12d6ec875b37
    case: TC-core-native-verbs-xp-keys
    case_digest: e07edee4a748a4fe098d0c79756b7dfcfef26cc227d3fd9836843af582bfea95
    criteria: TOB-10, TOB-15
    requirements: REQ-core-41
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-17T04:26:43Z
    duration_seconds: 1
    actor: unknown agent (hc t1t7)
```
