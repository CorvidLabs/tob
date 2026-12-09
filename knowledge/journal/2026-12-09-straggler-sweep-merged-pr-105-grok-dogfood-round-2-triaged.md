---
id: 2026-12-09-straggler-sweep-merged-pr-105-grok-dogfood-round-2-triaged
title: "Straggler sweep merged (PR #105); Grok dogfood round 2 triaged"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-09
time: 2026-12-09T07:04:34Z
kind: shipped
links: []
actor:
  - terminal: t14z
---
# Straggler sweep merged (PR #105); Grok dogfood round 2 triaged

Grok's dogfood round 2 on merged main verified the whole roster cycle clean and found one MAJOR: README/REQ-core-2/REQ-core-9/docs/OMLX.md still seated retired models. Fixed via the finish-the-retired-seat-straggler-sweep change (worker qwen4, review Bonsai verdict pass per Leif's direction, one corvid-agent round caught my spec-copy dropping REQ-core-53 and the REQ-core-2/9 hunks — both restored), Leif accepted the scoped review ('Yes, accept + ship + release'), PR #105 squash-merged at e8a4457e, CI green. Machine seats file hand-edited with Leif's OK (qwen38/deepseek seats → qwen4/bonsai, backup kept in tmp). Release cut is next.

