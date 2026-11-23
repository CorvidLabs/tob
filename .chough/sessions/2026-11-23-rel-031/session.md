---
kind: session
id: 2026-11-23-rel-031
aliases: [rel-031]
objective: "Release 0.3.1: q-5 spec-ownership dedupe, drop the tob image default subcommand, version bump to 0.3.1 (all ordered by Leif, 'yes all yes', 2026-11-23)"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: release-0-3-1-prep
pr: ""
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
cases: []
design: []
files: []
observations:
  - 2026-11-23-tc-image-comfyui-workflow-wiring
  - 2026-11-23-tc-image-comfyui-status-json-stable
  - 2026-11-23-tc-image-comfyui-wait-loop
  - 2026-11-23-tc-image-comfyui-down-paths
  - 2026-11-23-tc-image-comfyui-filename
  - 2026-11-23-tc-image-comfyui-graph-matches-captured-object-info
  - 2026-11-23-tc-image-comfyui-http400-node-errors
  - 2026-11-23-tc-image-comfyui-wait-error-kinds
  - 2026-11-23-tc-image-comfyui-status-live-shape
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Release 0.3.1: q-5 spec-ownership dedupe, drop the tob image default subcommand, version bump to 0.3.1 (all ordered by Leif, 'yes all yes', 2026-11-23)

## Goal

Release 0.3.1: q-5 spec-ownership dedupe, drop the tob image default subcommand, version bump to 0.3.1 (all ordered by Leif, 'yes all yes', 2026-11-23)

## Where it stands

## Decisions and why

- 0xLeif decided "Implementation review of release-0-3-1-prep": "I approve" (Leif in the q-1 orchestrator chat, 2026-11-23); recorded by tob-quest-orchestrator (pi), recording at Leif's explicit instruction that chough drives specsync; a relayed claim, not authenticated; the scoped review of release-0-3-1-prep was already current, so no review ran

## What was verified

- [Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-workflow-wiring.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-status-json-stable.md)
- [Ran swift test --filter ComfyUITests --filter testWaitForPromptPollsUntilTheJobSucceeds for TC-image-comfyui-wait-loop: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-wait-loop.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-down-paths.md)
- [Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-filename.md)
- [Ran swift test --filter ComfyUITests --filter testTextToImageGraphMatchesCapturedObjectInfoFixtures for TC-image-comfyui-graph-matches-captured-object-info: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-graph-matches-captured-object-info.md)
- [Ran swift test --filter ComfyUITests --filter testQueuePromptDecodesNodeErrorsFromHTTP400 for TC-image-comfyui-http400-node-errors: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-http400-node-errors.md)
- [Ran swift test --filter ComfyUITests --filter testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors for TC-image-comfyui-wait-error-kinds: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-wait-error-kinds.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0).](evidence/2026-11-23-tc-image-comfyui-status-live-shape.md)

## Open threads

## Timeline

- 2026-11-23T00:03:04Z · start · intent → intent · rel-031 ^t-6411a5
  - revision: 58e6083e48d0c214e3404136a33af3ca2304ebad
  - by: unknown agent (hc t14g)
- 2026-11-23T00:06:08Z · advance · intent → design ·  ^t-da94f0
  - native_change: release-0-3-1-prep
  - revision: 58e6083e48d0c214e3404136a33af3ca2304ebad
  - by: unknown agent (hc t14g)
- 2026-11-23T00:06:08Z · skip · design → plan · CLI behavior change with no visuals; design stage does not apply ^t-15441f
  - native_change: release-0-3-1-prep
  - revision: 58e6083e48d0c214e3404136a33af3ca2304ebad
  - by: unknown agent (hc t14g)
- 2026-11-23T00:06:09Z · advance · plan → build · native:approved ^t-b2b7f6
  - native_change: release-0-3-1-prep
  - gate: native:approved
  - revision: 58e6083e48d0c214e3404136a33af3ca2304ebad
  - by: unknown agent (hc t14g)
- 2026-11-23T00:37:44Z · direct-native-write · build → build · release-0-3-1-prep's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-cc4a66
  - native_change: release-0-3-1-prep
  - revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
  - direct_write:
    - change: release-0-3-1-prep
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-23T00:37:44Z · advance · build → test · native:verifying ^t-c839b0
  - native_change: release-0-3-1-prep
  - gate: native:verifying
  - revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
  - by: unknown agent (hc t14g)
- 2026-11-23T00:38:12Z · direct-native-write · test → test · release-0-3-1-prep's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-16f7bf
  - native_change: release-0-3-1-prep
  - revision: 708d14ad4baa7d4c07a6db4191e3daea602325e5
  - direct_write:
    - change: release-0-3-1-prep
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-23T00:38:12Z · advance · test → accept · native:verifying ^t-1ddff7
  - native_change: release-0-3-1-prep
  - gate: native:verifying
  - revision: 708d14ad4baa7d4c07a6db4191e3daea602325e5
  - by: unknown agent (hc t14g)
- 2026-11-23T00:38:17Z · gate-opened · accept → accept · Implementation review of release-0-3-1-prep ^t-cba658
  - native_change: release-0-3-1-prep
  - revision: 9fab12acba486b95dc867bf13e035132b90a0ec7
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14g)
- 2026-11-23T02:20:29Z · direct-native-write · accept → accept · release-0-3-1-prep's lifecycle records changed outside Chough: state.json changed, review.json added, review-attempts.json added, verification.json changed, verification-attempts.json changed; state stays verifying ^t-3da0b9
  - native_change: release-0-3-1-prep
  - revision: 005d6ad651e6e50ba0745639675aea32d847d176
  - direct_write:
    - change: release-0-3-1-prep
    - files:
      - state.json: changed
      - review.json: added
      - review-attempts.json: added
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14g)
- 2026-11-23T02:20:29Z · gate-closed · accept → accept · Implementation review of release-0-3-1-prep ^t-dd4124
  - native_change: release-0-3-1-prep
  - revision: 005d6ad651e6e50ba0745639675aea32d847d176
  - relayed_by:
    - decided_by: 0xLeif
    - words: I approve
    - where: Leif in the q-1 orchestrator chat, 2026-11-23
    - recorded_by: tob-quest-orchestrator (pi), recording at Leif's explicit instruction that chough drives specsync
  - by: unknown agent (hc t14g)
- 2026-11-23T02:20:38Z · advance · accept → done · native:archived ^t-54ae0a
  - native_change: release-0-3-1-prep
  - gate: native:archived
  - revision: 005d6ad651e6e50ba0745639675aea32d847d176
  - by: unknown agent (hc t14g)
