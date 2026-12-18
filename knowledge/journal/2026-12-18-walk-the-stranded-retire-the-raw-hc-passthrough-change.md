---
id: 2026-12-18-walk-the-stranded-retire-the-raw-hc-passthrough-change
title: Walk the stranded retire-the-raw-hc-passthrough change
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-18
time: 2026-12-18T02:10:43Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-18-q-14-3-ship.md
  - .specsync/archive/changes/2026-12-18-retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the/
record: .chough/archive/sessions/2026-12-18-q-14-3-ship.md
actor:
  - terminal: t1t7
---
# Walk the stranded retire-the-raw-hc-passthrough change

Walk the stranded retire-the-raw-hc-passthrough change (scope approved by Leif 2026-12-17, verified at 8cc42d0) through its human review and ship - the residue ship archived the shared session before this change moved to accept, which the PR #158 CI archive gate correctly flags

Why: 0xLeif decided "Approve intent": "Approve + include residue; migrate both (live-suite.sh lines to tob agents --json, retire the fledge.toml [tasks.hc] lane)" (pi chat session 01a281a3-d99f-7157-9573-996c6a5b4949, structured interview answers approving exactly this change's scope, 2026-12-17 07:04 America/Denver); recorded by GLM-5.3-Flash-oQ4e-mtp (pi…

Verified: Ran swift test --filter HcRetirementTests for TC-core-hc-passthrough-retired: passed (exit 0).

Read more: [the story](../../.chough/archive/sessions/2026-12-18-q-14-3-ship.md) · [the archived change](../../.specsync/archive/changes/2026-12-18-retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the/)
