---
id: 2026-12-06-swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek
title: Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1…
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-06
time: 2026-12-06T16:09:40Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-06-t14z-deepseek-swap.md
  - .specsync/archive/changes/2026-12-06-swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder/
record: .chough/archive/sessions/2026-12-06-t14z-deepseek-swap.md
actor:
  - terminal: t14z
---
# Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1…

Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1 Flash Coder: update docs/OMLX.md, docs/ORCHESTRATION.md, docs/DESIGN-provider-layer.md, replace the flint templates in herdr-templates/ with the deepseek ones, and keep the team table honest. Covers TOB-5 (local-first seats).

Why: leif decided "Implementation review of swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder (PR #99)": "Yes" (pi chat (pi harness session t14z), 2026-12-06: Leif's reply 'Yes' confirming the accept decision for the DeepSeek seat swap (PR #99)); recorded by pi-t14z; a relayed claim, not authenticated; ran specsync change review…

Verified: swift test: 552 executed, 1 skipped, 0 failures (DaemonTests 28, DashboardTests 12 incl testModelKeyFromAgentName w-pi-tob→deepseek and testParseScorecardKeepsTeamModelsOnly DeepSeek row, OnboardTests 22…

Read more: [the story](../../.chough/archive/sessions/2026-12-06-t14z-deepseek-swap.md) · [the archived change](../../.specsync/archive/changes/2026-12-06-swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder/)
