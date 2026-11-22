---
id: 2026-11-22-comfyui-backend-for-tob-image
title: ComfyUI backend for tob image
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-22
time: 2026-11-22T21:09:35Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-22-fix-19.md
  - .specsync/archive/changes/2026-11-22-comfyui-backend-for-image-generate-plus-an-image-status-command/
record: .chough/archive/sessions/2026-11-22-fix-19.md
actor:
  - terminal: t143
---
# ComfyUI backend for tob image

ComfyUI backend for tob image (issue 19)

Why: Leif decided "Approve the scope of comfyui-backend-for-image-generate-plus-an-image-status-command": "Yes" (Leif's reply in the glm-comfy terminal (hc t143), 2026-11-22T18:29:44Z); recorded by glm-comfy (hc t143); a relayed claim, not authenticated; ran specsync change approve comfyui-backend-for-image-generate-plus-an-image-status-command as 0xLeif

Verified: swift test on the materialized tree: 111 tests, 0 failures (31 ComfyUI tests covering workflow wiring, wait loop, status JSON stability, down paths, filenames). All five image.comfy-backend cases passed via chough cases run. Real-path checks with ComfyUI down: tob image status exits 1 with the isn't-running line, --json stable up:false.

Next: Should ComfyUI start at login (launchd agent or outlived Herdr terminal), or stay started only by hand in the comfyui terminal as today?

Read more: [the story](../../.chough/archive/sessions/2026-11-22-fix-19.md) · [the archived change](../../.specsync/archive/changes/2026-11-22-comfyui-backend-for-image-generate-plus-an-image-status-command/)
