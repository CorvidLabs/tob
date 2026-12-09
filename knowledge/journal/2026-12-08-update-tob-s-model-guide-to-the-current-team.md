---
id: 2026-12-08-update-tob-s-model-guide-to-the-current-team
title: Update tob's model guide to the current team
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-08
time: 2026-12-08T22:25:58Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-08-2026-12-08-fix-guide-models-flint-to-ternary.md
  - .specsync/archive/changes/2026-12-08-update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat/
record: .chough/archive/sessions/2026-12-08-2026-12-08-fix-guide-models-flint-to-ternary.md
actor:
  - terminal: t14z
---
# Update tob's model guide to the current team

Update tob's model guide to the current team: orchestraSummary in Sources/TobKit/TobKit.swift and docs/MODELS.md still seat Flint (omlx/flint-oQ4e, flint-worker/flint-reviewer), which the server no longer serves; the third seated model is Ternary-Bonsai-2.5-27B-mlx-2bit (short name 404s). Correct context-window wording (guide says 256K for all; server reports GLM/Qwen 1048576, Ternary 262144). Wording-drift test must lock the new seats. Found by Grok's 2026-12-08 test (MAJOR-2).

Verified: swift test at df5abb5: 589 tests, 1 skipped, 0 failures (full suite; WordingDriftTests 3/3 green); tob guide models names exactly the served team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit) with zero flint seats.

Read more: [the story](../../.chough/archive/sessions/2026-12-08-2026-12-08-fix-guide-models-flint-to-ternary.md) · [the archived change](../../.specsync/archive/changes/2026-12-08-update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat/)
