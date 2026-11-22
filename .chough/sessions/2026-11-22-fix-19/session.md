---
kind: session
id: 2026-11-22-fix-19
aliases: [fix-19]
objective: ComfyUI backend for tob image (issue 19)
intent_scope: ""
modules: []
stage: plan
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
blockers:
  - "specsync refuses every active-change read on this checkout: workflow-v2 baseline cutoff must be an ancestor of its introduction's first parent"
waiting_on_human: []
run_consents: []
next: Artifacts complete; run chough change ready, then open the scope gate for Leif
---
# ComfyUI backend for tob image (issue 19)

## Goal

ComfyUI backend for tob image (issue 19)

## Where it stands

## Decisions and why

## What was verified

## Open threads

- How should the workflow-v2 baseline on main be repaired so a new SpecSync change can be read: restore the dropped baseline commits, re-adopt the baseline at a reachable cutoff, or another way?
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
