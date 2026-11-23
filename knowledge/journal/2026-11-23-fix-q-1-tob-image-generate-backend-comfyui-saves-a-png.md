---
id: 2026-11-23-fix-q-1-tob-image-generate-backend-comfyui-saves-a-png
title: "Fix q-1: tob image generate --backend comfyui saves a PNG"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-23
time: 2026-11-23T00:00:48Z
kind: shipped
links: [.chough/archive/sessions/2026-11-22-fix-q1.md, .specsync/archive/changes/2026-11-23-fix-q1/]
record: .chough/archive/sessions/2026-11-22-fix-q1.md
actor:
  - terminal: t14g
---
# Fix q-1: tob image generate --backend comfyui saves a PNG

Fix q-1: tob image generate --backend comfyui saves a PNG

Why: 0xLeif decided "Implementation review of fix-q1": "i approve" (Leif in the q-1 orchestrator chat, 2026-11-22); recorded by tob-quest-orchestrator (pi), recording at Leif's explicit instruction; a relayed claim, not authenticated; ran specsync change review fix-q1 as 0xLeif with verdict pass

Verified: Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0). - 3a48ceee67a4; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-22-fix-q1.md) · [the archived change](../../.specsync/archive/changes/2026-11-23-fix-q1/)
