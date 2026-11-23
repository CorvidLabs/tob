---
kind: session
id: 2026-11-22-fix-q1
aliases: [fix-q1]
objective: "Fix q-1: tob image generate --backend comfyui saves a PNG"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: fix-q1
pr: ""
criteria: [TOB-9, TOB-6, TOB-2]
requirements: [REQ-image-7, REQ-image-8]
cases: []
design: []
files:
  - Sources/TobKit/ComfyUI.swift
  - Tests/TobKitTests/ComfyUIFixtures.swift
  - Tests/TobKitTests/ComfyUITests.swift
  - Sources/<redacted:host-name>/<redacted:host-name>.swift
observations:
  - 2026-11-22-tc-image-comfyui-workflow-wiring
  - 2026-11-22-tc-image-comfyui-status-json-stable
  - 2026-11-22-tc-image-comfyui-wait-loop
  - 2026-11-22-tc-image-comfyui-down-paths
  - 2026-11-22-tc-image-comfyui-filename
  - 2026-11-22-tc-image-comfyui-graph-matches-captured-object-info
  - 2026-11-22-tc-image-comfyui-http400-node-errors
  - 2026-11-22-tc-image-comfyui-wait-error-kinds
  - 2026-11-22-tc-image-comfyui-status-live-shape
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Fix q-1: tob image generate --backend comfyui saves a PNG

## Goal

Fix q-1: tob image generate --backend comfyui saves a PNG

## Where it stands

## Decisions and why

- 0xLeif decided "Implementation review of fix-q1": "i approve" (Leif in the q-1 orchestrator chat, 2026-11-22); recorded by tob-quest-orchestrator (pi), recording at Leif's explicit instruction; a relayed claim, not authenticated; ran specsync change review fix-q1 as 0xLeif with verdict pass

## What was verified

- [Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-workflow-wiring.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-status-json-stable.md)
- [Ran swift test --filter ComfyUITests --filter testWaitForPromptPollsUntilTheJobSucceeds for TC-image-comfyui-wait-loop: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-wait-loop.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-down-paths.md)
- [Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-filename.md)
- [Ran swift test --filter ComfyUITests --filter testTextToImageGraphMatchesCapturedObjectInfoFixtures for TC-image-comfyui-graph-matches-captured-object-info: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-graph-matches-captured-object-info.md)
- [Ran swift test --filter ComfyUITests --filter testQueuePromptDecodesNodeErrorsFromHTTP400 for TC-image-comfyui-http400-node-errors: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-http400-node-errors.md)
- [Ran swift test --filter ComfyUITests --filter testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors for TC-image-comfyui-wait-error-kinds: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-wait-error-kinds.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-status-live-shape.md)

## Open threads

## Timeline

- 2026-11-22T22:15:45Z · start · intent → intent · fix-q1 ^t-a9a239
  - revision: bd5f748b4783191aff382becb4d0514897829cb2
  - by: unknown agent (hc t14g)
- 2026-11-22T22:22:02Z · direct-native-write · intent → intent · fix-q1's lifecycle records changed outside Chough: state.json changed, approvals.json changed; state draft → approved ^t-fa79a1
  - native_change: fix-q1
  - revision: 01b1a4a00bae14f65609d58439a871ca390bfb01
  - direct_write:
    - change: fix-q1
    - files:
      - state.json: changed
      - approvals.json: changed
    - before_state: draft
    - after_state: approved
  - by: unknown agent (hc t14g)
- 2026-11-22T22:22:02Z · advance · intent → design ·  ^t-b86988
  - native_change: fix-q1
  - revision: 01b1a4a00bae14f65609d58439a871ca390bfb01
  - by: unknown agent (hc t14g)
- 2026-11-22T22:22:04Z · skip · design → plan · CLI bug fix; no visuals or interactions change, so the design stage does not apply ^t-75b0ed
  - native_change: fix-q1
  - revision: 01b1a4a00bae14f65609d58439a871ca390bfb01
  - by: unknown agent (hc t14g)
- 2026-11-22T22:22:06Z · advance · plan → build · native:approved ^t-d69517
  - native_change: fix-q1
  - gate: native:approved
  - revision: 01b1a4a00bae14f65609d58439a871ca390bfb01
  - by: unknown agent (hc t14g)
- 2026-11-22T23:32:10Z · direct-native-write · build → build · fix-q1's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-d31791
  - native_change: fix-q1
  - revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
  - direct_write:
    - change: fix-q1
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-22T23:32:10Z · advance · build → test · native:verifying ^t-aa4bc1
  - native_change: fix-q1
  - gate: native:verifying
  - revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
  - by: unknown agent (hc t14g)
- 2026-11-22T23:36:46Z · advance · test → accept · native:verifying ^t-d64ef3
  - native_change: fix-q1
  - gate: native:verifying
  - revision: 0f96ea053a6f771a2a4407128400c8dcca2dac27
  - by: unknown agent (hc t14g)
- 2026-11-22T23:54:50Z · gate-opened · accept → accept · Implementation review of fix-q1 ^t-7e4ba9
  - native_change: fix-q1
  - revision: 3569f35b6b7394b1c6c7f7431604b5be7e0f6330
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14g)
- 2026-11-23T00:00:06Z · direct-native-write · accept → accept · fix-q1's lifecycle records changed outside Chough: state.json changed, approvals.json changed, review.json added, review-attempts.json added, verification.json changed, verification-attempts.json changed; state stays verifying ^t-0d7d79
  - native_change: fix-q1
  - revision: 55a2e27462631460fc74b587d69b3b882490d516
  - direct_write:
    - change: fix-q1
    - files:
      - state.json: changed
      - approvals.json: changed
      - review.json: added
      - review-attempts.json: added
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-23T00:00:06Z · gate-closed · accept → accept · Implementation review of fix-q1 ^t-72fe4a
  - native_change: fix-q1
  - revision: 55a2e27462631460fc74b587d69b3b882490d516
  - relayed_by:
    - decided_by: 0xLeif
    - words: i approve
    - where: Leif in the q-1 orchestrator chat, 2026-11-22
    - recorded_by: tob-quest-orchestrator (pi), recording at Leif's explicit instruction
    - native: specsync change review fix-q1
    - actor: 0xLeif
  - by: unknown agent (hc t14g)
- 2026-11-23T00:00:47Z · direct-native-write · accept → accept · fix-q1's lifecycle records changed outside Chough: state.json removed, approvals.json removed, review.json removed, review-attempts.json removed, verification.json removed, verification-attempts.json removed; state verifying → unknown ^t-c650cc
  - native_change: fix-q1
  - revision: 50a08361073dbef7456775cd0e74d84fff5a1660
  - direct_write:
    - change: fix-q1
    - files:
      - state.json: removed
      - approvals.json: removed
      - review.json: removed
      - review-attempts.json: removed
      - verification.json: removed
      - verification-attempts.json: removed
    - before_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-23T00:00:47Z · advance · accept → done · native:archived ^t-bf8207
  - native_change: fix-q1
  - gate: native:archived
  - revision: 50a08361073dbef7456775cd0e74d84fff5a1660
  - by: unknown agent (hc t14g)
