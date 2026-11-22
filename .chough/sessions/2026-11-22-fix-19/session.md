---
kind: session
id: 2026-11-22-fix-19
aliases: [fix-19]
objective: ComfyUI backend for tob image (issue 19)
intent_scope: ""
modules: []
stage: test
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
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue test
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

## What was verified

## Open threads

- How should the workflow-v2 baseline on main be repaired so a new SpecSync change can be read: restore the dropped baseline commits, re-adopt the baseline at a reachable cutoff, or another way? (resolved: Leif ordered the repair in chat and Grok approved the recipe: main was rebuilt locally (merge -s ours of the dropped adoption chain dffd25e1 onto 5812e29, then cherry-picks; baseline bytes unchanged; old line kept at backup/pre-rewrite-main). SpecSync reads active changes again.)
- Should ComfyUI start at login (launchd agent or outlived Herdr terminal), or stay started only by hand in the comfyui terminal as today?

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
