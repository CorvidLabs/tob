---
id: 2026-11-26-tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or
title: tob doctor exits 1 when chough or specsync is unavailable or the…
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T03:04:54Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q6-2.md
  - .specsync/archive/changes/2026-11-26-tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing/
record: .chough/archive/sessions/2026-11-25-q6-2.md
actor:
  - terminal: t14z
---
# tob doctor exits 1 when chough or specsync is unavailable or the…

tob doctor exits 1 when chough or specsync is unavailable or the project root is missing

Why: leif decided "Scope approval of tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z; native approval recorded by pi-t14z via chough change approve); recorded by pi-t195 worker (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Ran swift test --filter testDoctorSuccessPathStillExitsZero for TC-core-doctor-success: passed (exit 0). - a681fae12765; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q6-2.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing/)
