---
id: 2026-11-26-one-version-constant-for-the-tob-cli-and-tobkit
title: One version constant for the tob CLI and TobKit
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T03:04:25Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q6-3.md
  - .specsync/archive/changes/2026-11-26-one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift/
record: .chough/archive/sessions/2026-11-25-q6-3.md
actor:
  - terminal: t14z
---
# One version constant for the tob CLI and TobKit

One version constant for the tob CLI and TobKit, so the two can never drift

Why: leif decided "Scope approval of one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z; native approval recorded by pi-t14z via chough change approve); recorded by pi-t195 worker (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Ran swift test --filter testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch for TC-core-version-single-constant: passed (exit 0). - 8ba3d9495a42; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q6-3.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift/)
