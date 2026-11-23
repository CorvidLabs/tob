---
id: 2026-11-23-release-0-3-1-q-5-spec-ownership-dedupe
title: "Release 0.3.1: q-5 spec-ownership dedupe"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-23
time: 2026-11-23T02:20:41Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-23-rel-031.md
  - .specsync/archive/changes/2026-11-23-release-0-3-1-prep/
record: .chough/archive/sessions/2026-11-23-rel-031.md
actor:
  - terminal: t14g
---
# Release 0.3.1: q-5 spec-ownership dedupe

Release 0.3.1: q-5 spec-ownership dedupe, drop the tob image default subcommand, version bump to 0.3.1 (all ordered by Leif, 'yes all yes', 2026-11-23)

Why: 0xLeif decided "Implementation review of release-0-3-1-prep": "I approve" (Leif in the q-1 orchestrator chat, 2026-11-23); recorded by tob-quest-orchestrator (pi), recording at Leif's explicit instruction that chough drives specsync; a relayed claim, not authenticated; the scoped review of release-0-3-1-prep was already current, so no review ran

Verified: Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0). - 68a1eac9b8e9; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-23-rel-031.md) · [the archived change](../../.specsync/archive/changes/2026-11-23-release-0-3-1-prep/)
