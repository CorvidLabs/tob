---
kind: session
id: 2026-11-22-fix-19
aliases: [fix-19]
objective: ComfyUI backend for tob image (issue 19)
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
pr: ""
criteria: [TOB-1, TOB-2, TOB-5, TOB-6, TOB-8, TOB-9]
requirements: []
cases: []
design:
  - .specsync/changes/comfyui-backend-for-image-generate-plus-an-image-status-command/design.md
files: []
observations:
  - 2026-11-22-tc-image-comfyui-workflow-wiring
  - 2026-11-22-tc-image-comfyui-workflow-wiring-61fb99
  - 2026-11-22-tc-image-comfyui-workflow-wiring-5562b1
  - 2026-11-22-tc-image-comfyui-status-json-stable
  - 2026-11-22-tc-image-comfyui-wait-loop
  - 2026-11-22-tc-image-comfyui-down-paths
  - 2026-11-22-tc-image-comfyui-filename
  - 2026-11-22-tc-image-comfyui-filename-e52c21
  - 2026-11-22-tc-image-comfyui-workflow-wiring-379340
  - 2026-11-22-tc-image-comfyui-status-json-stable-51d8ed
  - 2026-11-22-tc-image-comfyui-wait-loop-a292fd
  - 2026-11-22-tc-image-comfyui-down-paths-8d134b
  - 2026-11-22-tc-image-comfyui-filename-aeb5f4
  - 2026-11-22-swift-test-on-the-materialized-tree-111-tests-0-failures-31
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# ComfyUI backend for tob image (issue 19)

## Goal

ComfyUI backend for tob image (issue 19)

## Where it stands

- Rebuilt main locally so the workflow-v2 baseline cutoff is reachable (40ee829..08e7535); SpecSync, chough change and chough cases check all work again
- Materialized the approved tob-vault (vault/core/pi) and quest deltas that never landed on main, and renamed the quest cases file to core.quest.cases.toml (1d33eaa)
- Change definition complete: artifacts, deltas/image.md (REQ-image-7, REQ-image-8, plus Modified spec-section ops), interview answered, ready exits 0

## Decisions and why

- Leif decided "Approve the scope of comfyui-backend-for-image-generate-plus-an-image-status-command": "Yes" (Leif's reply in the glm-comfy terminal (hc t143), 2026-11-22T18:29:44Z); recorded by glm-comfy (hc t143); a relayed claim, not authenticated; ran specsync change approve comfyui-backend-for-image-generate-plus-an-image-status-command as 0xLeif
- Leif decided "Implementation review of comfyui-backend-for-image-generate-plus-an-image-status-command": "comfyui yes at login and yes i approve" (glm-comfy terminal (hc t143): ship words 2026-11-22T20:56:55Z, rescope yes 2026-11-22T21:06:51Z); recorded by glm-comfy (hc t143); a relayed claim, not authenticated; ran specsync change review comfyui-backend-for-image-generate-plus-an-image-status-command as 0xLeif with verdict pass

## What was verified

- [Ran cargo test --locked --test TobKitTests -- --exact testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-workflow-wiring.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-workflow-wiring-61fb99.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testTextToImageWorkflowBuildsForEverySupportedModel for TC-image-comfyui-workflow-wiring: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-workflow-wiring-5562b1.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-status-json-stable.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testWaitForPromptReportsSuccessAfterRetriesAndTimesOut for TC-image-comfyui-wait-loop: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-wait-loop.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-down-paths.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-filename.md)
- [Ran cargo test --locked --test TobKitTests -- --exact testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: not-run (exit 101, tests run 0).](evidence/2026-11-22-tc-image-comfyui-filename-e52c21.md)
- [Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowBuildsForEverySupportedModel for TC-image-comfyui-workflow-wiring: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-workflow-wiring-379340.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-status-json-stable-51d8ed.md)
- [Ran swift test --filter ComfyUITests --filter testWaitForPromptReportsSuccessAfterRetriesAndTimesOut for TC-image-comfyui-wait-loop: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-wait-loop-a292fd.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-down-paths-8d134b.md)
- [Ran swift test --filter ComfyUITests --filter testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: passed (exit 0).](evidence/2026-11-22-tc-image-comfyui-filename-aeb5f4.md)
- [swift test on the materialized tree: 111 tests, 0 failures (31 ComfyUI tests covering workflow wiring, wait loop, status JSON stability, down paths, filenames). All five image.comfy-backend cases passed via chough cases run. Real-path checks with ComfyUI down: tob image status exits 1 with the isn't-running line, --json stable up:false.](evidence/2026-11-22-swift-test-on-the-materialized-tree-111-tests-0-failures-31.md)

## Open threads

- How should the workflow-v2 baseline on main be repaired so a new SpecSync change can be read: restore the dropped baseline commits, re-adopt the baseline at a reachable cutoff, or another way? (resolved: Leif ordered the repair in chat and Grok approved the recipe: main was rebuilt locally (merge -s ours of the dropped adoption chain dffd25e1 onto 5812e29, then cherry-picks; baseline bytes unchanged; old line kept at backup/pre-rewrite-main). SpecSync reads active changes again.)
- Should ComfyUI start at login (launchd agent or outlived Herdr terminal), or stay started only by hand in the comfyui terminal as today?
- Known-stale text left in specs/image/requirements.md on purpose (no delta op can own it; disclosed to Leif in the gate question, checker finding 4): the intro sentence "tob image 3d does not exist yet" (3d shipped in 0.2.0), the old Constraints bullet "One backend, one venv ... no second generation path" (contradicted by REQ-image-7's two-backend wording), and the Out of Scope 3d bullet. A future cleanup change should rewrite those three spots.
- Approvals #2/#3 of the native change carry words+relay only in the session records, not in the native note fields (note null, no relayed_by block). If specsync supports repair-relays later, backfill them; otherwise the gate message carries the words ("Yes I approve" 20:11:28Z; "yes I approve" 20:18:27Z, both Leif's own, relayed through Grok t11k before recording).
- A future push of main is a force-push (GitHub's main is the old line at d497822; local main is the rewritten line, 70 ahead / 3 behind) — Leif's call, with force-with-lease. Nothing pushed for fix-19 or the baseline repair.

## Timeline

- 2026-11-22T17:04:36Z · start · intent → intent · ComfyUI backend for tob image (issue 19) ^t-ad0f31
  - revision: d497822c50d6c0da5b040b00817dfae35cee45ad
  - by: unknown agent (hc t143)
- 2026-11-22T17:05:28Z · advance · intent → design ·  ^t-f69708
  - revision: d497822c50d6c0da5b040b00817dfae35cee45ad
  - by: unknown agent (hc t143)
- 2026-11-22T17:05:28Z · skip · design → plan · CLI change: no visuals or interactions change ^t-f14985
  - revision: d497822c50d6c0da5b040b00817dfae35cee45ad
  - by: unknown agent (hc t143)
- 2026-11-22T18:18:20Z · gate-opened · plan → plan · Approve the scope of comfyui-backend-for-image-generate-plus-an-image-status-command ^t-10cedc
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: e559c081b5df12e4ff11c17078930ea5212ee575
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t143)
- 2026-11-22T18:33:39Z · gate-closed · plan → plan · Approve the scope of comfyui-backend-for-image-generate-plus-an-image-status-command ^t-430621
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: 0c173ac6d506712366679db639192e56f91f18c5
  - relayed_by:
    - decided_by: Leif
    - words: Yes
    - where: Leif's reply in the glm-comfy terminal (hc t143), 2026-11-22T18:29:44Z
    - recorded_by: glm-comfy (hc t143)
    - native: specsync change approve comfyui-backend-for-image-generate-plus-an-image-status-command
    - actor: 0xLeif
  - by: unknown agent (hc t143)
- 2026-11-22T18:33:53Z · advance · plan → build · native:approved ^t-23da0d
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - gate: native:approved
  - revision: d9d816d990f7afcb2aacdab5871465d0d1b9110a
  - by: unknown agent (hc t143)
- 2026-11-22T19:02:42Z · advance · build → test · native:approved ^t-168724
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - gate: native:approved
  - revision: ca1127458796ed7c406765eda1796c569391c80f
  - by: unknown agent (hc t143)
- 2026-11-22T20:29:07Z · direct-native-write · test → test · comfyui-backend-for-image-generate-plus-an-image-status-command's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-92d094
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: 0e967749db68d97ce2aae0e503d48ce9aa3f0f37
  - direct_write:
    - change: comfyui-backend-for-image-generate-plus-an-image-status-command
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t143)
- 2026-11-22T20:29:07Z · advance · test → accept · native:verifying ^t-02d6ca
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - gate: native:verifying
  - revision: 0e967749db68d97ce2aae0e503d48ce9aa3f0f37
  - by: unknown agent (hc t143)
- 2026-11-22T20:55:54Z · gate-opened · accept → accept · Implementation review of comfyui-backend-for-image-generate-plus-an-image-status-command ^t-11772d
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: fb5a3d064c5cfbd4e2f1030cd87a1daef1b51f22
  - holds: accept
  - drives: review
  - by: unknown agent (hc t143)
- 2026-11-22T21:09:34Z · direct-native-write · accept → accept · comfyui-backend-for-image-generate-plus-an-image-status-command's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-ac0474
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: 2866865ccc268044b2128e566ba2003e35e42f25
  - direct_write:
    - change: comfyui-backend-for-image-generate-plus-an-image-status-command
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t143)
- 2026-11-22T21:09:34Z · gate-closed · accept → accept · Implementation review of comfyui-backend-for-image-generate-plus-an-image-status-command ^t-971585
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - revision: 2866865ccc268044b2128e566ba2003e35e42f25
  - relayed_by:
    - decided_by: Leif
    - words: comfyui yes at login and yes i approve
    - where: glm-comfy terminal (hc t143): ship words 2026-11-22T20:56:55Z, rescope yes 2026-11-22T21:06:51Z
    - recorded_by: glm-comfy (hc t143)
    - summary_digest: 4cea66d64c73a9fca358b7fbe7de85aa307aa9db93b9cfaa469198b95d24cfd8
    - list: adf272886eb8
    - native: specsync change review comfyui-backend-for-image-generate-plus-an-image-status-command
    - actor: 0xLeif
  - by: unknown agent (hc t143)
- 2026-11-22T21:09:35Z · advance · accept → done · native:archived ^t-6cca7e
  - native_change: comfyui-backend-for-image-generate-plus-an-image-status-command
  - gate: native:archived
  - revision: 2866865ccc268044b2128e566ba2003e35e42f25
  - by: unknown agent (hc t143)
