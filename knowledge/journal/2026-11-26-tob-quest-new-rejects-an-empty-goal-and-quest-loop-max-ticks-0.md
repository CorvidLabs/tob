---
id: 2026-11-26-tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0
title: tob quest new rejects an empty goal and quest loop --max-ticks 0…
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T03:05:13Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q6-4.md
  - .specsync/archive/changes/2026-11-26-tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick/
record: .chough/archive/sessions/2026-11-25-q6-4.md
actor:
  - terminal: t14z
---
# tob quest new rejects an empty goal and quest loop --max-ticks 0…

tob quest new rejects an empty goal and quest loop --max-ticks 0 runs no tick

Why: leif decided "Scope approval of tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z; native approval recorded by pi-t14z via chough change approve); recorded by pi-t195 worker (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Ran swift test --filter testQuestLoopJSONRejectsNegativeMaxTicks for TC-core-quest-loop-json-max-ticks-negative: passed (exit 0). - 6b5bba9ec883; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q6-4.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick/)
