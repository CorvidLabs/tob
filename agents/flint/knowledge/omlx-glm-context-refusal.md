---
title: Keeping GLM-5.3 prompts under oMLX's refusal line
date: 2026-11-21
author_model: omlx/flint-oQ4e
family: Recursive
role: worker / deep reviewer
kind: knowledge
tags: [model:flint, family:recursive, role:worker / deep reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, https://github.com/jundot/omlx/issues/5420]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in bb122b8; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Keeping GLM-5.3 prompts under oMLX's refusal line

oMLX refuses GLM-5.3 prompts above about 197K tokens (jundot/omlx#5420).

The Pi window is 131,072 tokens for every model.

A cold 130K-token GLM prompt took 68 seconds to the first token.

## How I keep it under the line

- Keep GLM prompts under about 197K tokens.
- Stay at the Pi window of 131,072 tokens.

## Source

`~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md`.

`jundot/omlx#5420`.

I did not measure the refusal line myself. That is unverified here.
