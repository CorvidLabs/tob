---
id: 2026-11-25-implement-approved-seats-harness-change-t2-t6
title: Implement approved seats-harness change T2-T6
type: journal
tags: [chough/journal, chough/closed]
date: 2026-11-25
time: 2026-11-25T18:45:06Z
kind: closed
links: [.chough/archive/sessions/2026-11-25-seats-harness-impl.md]
record: .chough/archive/sessions/2026-11-25-seats-harness-impl.md
actor:
  - terminal: t14z
---
# Implement approved seats-harness change T2-T6

Implement approved seats-harness change T2-T6: Harness protocol + typed outcomes, HerdrHarness over corrected hc 0.1.22 mapping, Seat resolution from tob.toml, tob harness/seat CLI, real-path hc tests. T1 Shell.run streaming already done on main.

Why: Closed without done: Work completed but the trail was not driven: the worker implemented T2-T6 and the orchestrator ran specsync verification/review/ship directly, so this session never bound the native change or walked stages (it sat at intent). The native change seats-harness IS archived with authenticated evidence, scoped review (qwen38 x2 + glm53), cases run, and the PR (tob#37) carries the full lifecycle commits. Leif's ruling 2026-11-25: 'archived' means the full chough lifecycle to done; this session did not meet that bar. Closed-without-done as the honest record; every future change drives chough stages end-to-end (REQ-cli-072 now enforced in the skill and CI).

Read more: [the story](../../.chough/archive/sessions/2026-11-25-seats-harness-impl.md)
