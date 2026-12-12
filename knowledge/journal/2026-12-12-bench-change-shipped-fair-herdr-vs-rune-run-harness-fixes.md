---
id: 2026-12-12-bench-change-shipped-fair-herdr-vs-rune-run-harness-fixes
title: "Bench change shipped: fair Herdr-vs-Rune run + harness fixes"
type: journal
tags: [chough/journal, chough/closed]
date: 2026-12-12
time: 2026-12-12T16:17:50Z
kind: closed
links:
  - 99
  - .chough/archive/sessions/2026-12-06-rune-bench-1.md
  - .specsync/archive/changes/2026-12-06-fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file/
record: .chough/archive/sessions/2026-12-06-rune-bench-1.md
actor:
  - terminal: t1t7
---
# Bench change shipped: fair Herdr-vs-Rune run + harness fixes

Ticket A shipped: fair harness bench (REQ-core-53) — herdr 150.7 vs rune 147.6 tok/s (near tie, indicative only: delivered prompts differed, walls not same-measured — bench 2 on the fixed harness is the decision bench). Harness fixes: rune boot-quiet (pump-based, ~3.5s), herdr message-settle status-aware, PiSessionUsageSampler. Two rune-dispatched reviews (qwen4: reworked; glm53: pass), three checker rounds, Leif renewed scope in pi chat and said 'Yes, ship it'. Change archived; 579 tests green. Next: ticket B — daemon-owned persistent rune sessions, template-body delivery on rune, unified tob agent status.

Read more: the pull request 99 · [the story](../../.chough/archive/sessions/2026-12-06-rune-bench-1.md) · [the archived change](../../.specsync/archive/changes/2026-12-06-fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file/)
