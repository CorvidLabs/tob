---
kind: session
id: 2026-12-14-daemon-spawn-name-collision
aliases: [daemon-spawn-name-collision]
objective: "The daemon's fixed seat spawn names (tob-<seat>) collide with still-live prior sessions (name_taken): every later scheduled slot for that seat errors spawn-failed. Fix: the daemon reaps its seat's stale live session before spawning (kill-and-respawn), per-slot fallback naming is not in scope unless the reap proves insufficient. Source: root-cause investigation 2026-12-14, daemon bug filed in chough repo; Leif approved scope in pi chat ('i approve')."
stage: done
stage_status: archived
iteration: 1
native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
criteria: [DAEMON-9, DAEMON-10]
closed: 2026-12-21
outcome: closed-without-done
---
# The daemon's fixed seat spawn names (tob-<seat>) collide with still-live prior sessions (name_taken): every later scheduled slot for that seat errors spawn-failed. Fix: the daemon reaps its seat's stale live session before spawning (kill-and-respawn), per-slot fallback naming is not in scope unless the reap proves insufficient. Source: root-cause investigation 2026-12-14, daemon bug filed in chough repo; Leif approved scope in pi chat ('i approve').

## Goal

The daemon's fixed seat spawn names (tob-<seat>) collide with still-live prior sessions (name_taken): every later scheduled slot for that seat errors spawn-failed. Fix: the daemon reaps its seat's stale live session before spawning (kill-and-respawn), per-slot fallback naming is not in scope unless the reap proves insufficient. Source: root-cause investigation 2026-12-14, daemon bug filed in chough repo; Leif approved scope in pi chat ('i approve').

## Where it stands

## Decisions and why

- leif decided "daemon reap-before-spawn scope approval: kill-and-respawn the seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); per-slot names and the hc name_taken kind are out of scope": "i approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-14 ~18:40 local — Leif's reply to my report of the daemon spawn-failed root cause and proposed fix scope (kill-and-respawn or per-slot names + surface name_taken); this record closes only this session's scope gate, not the inactive q-18-1 review gate also in the list); recorded by pi agent (GLM-5.3-Flash orchestrator seat, tob daemon reap fix); a relayed claim, not authenticated; ran specsync change approve the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job as 0xLeif
- leif decided "Implementation review of the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job: the daemon reaps a seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); scope gate approved on your 'i approve'; 854 tests 0 failures; the change ships as a PR to tob main": "ship it" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-14 ~19:10 local — Leif's 'ship it' replying to my ship-gate ask (review gate for the daemon reap-before-spawn change; both reviewer families PASS, findings closed, 854 tests 0 failures). Closes only this session's review gate.); recorded by pi agent (GLM-5.3-Flash orchestrator seat, tob daemon reap fix); a relayed claim, not authenticated; ran specsync change review the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job as 0xLeif with verdict pass
- Closed without done: Cycle complete: stage done, change the-daemon-reaps-a-seat-s-still-live-session... shipped; session finished but never closed

## What was verified

## Bugs

None.

## Open threads

## Timeline

- 2026-12-14T01:34:10Z · start · intent → intent · The daemon's fixed seat spawn names (tob-<seat>) collide with still-live prior sessions (name_taken): every later scheduled slot for that seat errors spawn-failed. Fix: the daemon reaps its seat's stale live session before spawning (kill-and-respawn), per-slot fallback naming is not in scope unless the reap proves insufficient. Source: root-cause investigation 2026-12-14, daemon bug filed in chough repo; Leif approved scope in pi chat ('i approve'). ^t-782cd5
  - revision: 8eaa872ca9a2916df48f104c575f1f840449b21d
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:35:59Z · gate-opened · intent → intent · daemon reap-before-spawn scope approval: kill-and-respawn the seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); per-slot names and the hc name_taken kind are out of scope ^t-403fe6
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:36:52Z · gate-closed · intent → intent · daemon reap-before-spawn scope approval: kill-and-respawn the seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); per-slot names and the hc name_taken kind are out of scope ^t-40a174
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - relayed_by:
    - decided_by: leif
    - words: i approve
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-14 ~18:40 local — Leif's reply to my report of the daemon spawn-failed root cause and proposed fix scope (kill-and-respawn or per-slot names + surface name_taken); this record closes only this session's scope gate, not the inactive q-18-1 review gate also in the list
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, tob daemon reap fix)
    - summary_digest: 46b61cf9b0e6d0c38b45c70941c3ed2856fe7ea95fd4eb273b9f2a74a1fcf695
    - list: 2330e82130f9
    - native: specsync change approve the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:37:04Z · advance · intent → design ·  ^t-3af5c7
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:37:04Z · advance · design → plan ·  ^t-6b7607
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:37:04Z · advance · plan → build · native:approved ^t-5649cf
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - gate: native:approved
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:37:04Z · advance · build → test · native:approved ^t-48b138
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - gate: native:approved
  - revision: 64f21104dd2550128841c694a4574b34d3fc35a9
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:58:12Z · advance · test → accept · native:approved ^t-919c60
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - gate: native:approved
  - revision: e7b707a01a786741c21a2b2274da3e55d4b05c93
  - by: unknown agent (hc t1t7)
- 2026-12-14T01:58:54Z · gate-opened · accept → accept · Implementation review of the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job: the daemon reaps a seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); scope gate approved on your 'i approve'; 854 tests 0 failures; the change ships as a PR to tob main ^t-e31da4
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: 2a0eaf8da69cfaef7e76a35e71b95a4d9d946fd1
  - holds: accept
  - drives: review
  - by: unknown agent (hc t1t7)
- 2026-12-14T02:33:06Z · direct-native-write · accept → accept · the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-7226a8
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: e90cb79289c3c5058c634e7e57c3c92240c58997
  - direct_write:
    - change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1t7)
- 2026-12-14T02:33:06Z · direct-native-write · accept → accept · the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job's lifecycle records changed outside Chough: state.json changed, approvals.json changed; state verifying → draft ^t-2ae79d
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: e90cb79289c3c5058c634e7e57c3c92240c58997
  - direct_write:
    - change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
    - files:
      - state.json: changed
      - approvals.json: changed
    - before_state: verifying
    - after_state: draft
  - by: unknown agent (hc t1t7)
- 2026-12-14T02:33:06Z · direct-native-write · accept → accept · the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job's lifecycle records changed outside Chough: state.json changed, verification.json changed, verification-attempts.json changed; state approved → verifying ^t-da1900
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: e90cb79289c3c5058c634e7e57c3c92240c58997
  - direct_write:
    - change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
    - files:
      - state.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1t7)
- 2026-12-14T02:33:06Z · gate-closed · accept → accept · Implementation review of the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job: the daemon reaps a seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); scope gate approved on your 'i approve'; 854 tests 0 failures; the change ships as a PR to tob main ^t-8ace82
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - revision: e90cb79289c3c5058c634e7e57c3c92240c58997
  - relayed_by:
    - decided_by: leif
    - words: ship it
    - where: pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-14 ~19:10 local — Leif's 'ship it' replying to my ship-gate ask (review gate for the daemon reap-before-spawn change; both reviewer families PASS, findings closed, 854 tests 0 failures). Closes only this session's review gate.
    - recorded_by: pi agent (GLM-5.3-Flash orchestrator seat, tob daemon reap fix)
    - summary_digest: 3dbed7e45bdff79a962e9fabff5adfed6c75063e0bae47b4d31443c30592c3fa
    - list: 1f93660dd9ff
    - native: specsync change review the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
    - actor: 0xLeif
  - by: unknown agent (hc t1t7)
- 2026-12-14T02:33:07Z · advance · accept → done · native:archived ^t-077edc
  - native_change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
  - gate: native:archived
  - revision: e90cb79289c3c5058c634e7e57c3c92240c58997
  - by: unknown agent (hc t1t7)

Closed 2026-12-21: closed-without-done.

## Receipts

```yaml
receipts: []
```
