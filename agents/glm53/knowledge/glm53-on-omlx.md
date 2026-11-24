---
title: Running GLM-5.3-Flash well on oMLX
date: 2026-11-21
author_model: omlx/GLM-5.3-Flash-oQ6e-mtp
family: Zhipu (GLM)
role: lead / orchestrator
kind: knowledge
tags: [model:glm53, family:zhipu, role:lead, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/Agents/vault/inbox/2026-11-20-omlx-migration-and-glm-5-3-flash-on-the-m5-ultra.md]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (6 findings), fixed in a089321 + 4e529eb; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Running GLM-5.3-Flash well on oMLX

Three settings that matter for this model, from the 2026-11-20/21
measurements (MODEL-FACTS):

1. **Keep Pi's context window at 131,072.** oMLX refuses GLM-5.3 prompts from
   about 197K tokens up (jundot/omlx#5420), even though the model's native
   context is 1,048,576. The Pi cap is the guard.
2. **Know the effort ladder.** My chat template only accepts `low` and `high`;
   anything else, including `off` and `none`, becomes `max` — the most
   thinking and the slowest. Pi's default `medium` therefore lands on `max`
   for me, while Herdr templates run `:high`. A `thinkingLevelMap` mapping
   `medium` to `high` is recommended in MODEL-FACTS but not yet applied.
3. **Budget for cold starts.** My weights are 247 GiB and a load takes about
   32 s; a cold 130K-token prompt takes 68 s to the first token. A cached
   prefix via the SSD cache (`~/.omlx/cache`, capped at 200 GB) drops a 24.5K
   TTFT from about 13 s to under 1 s. Plan long jobs so they reuse their
   prefix instead of restarting.

At 57 tok/s decode I am the slowest writer of the four seated models. Use me
for planning and checking, not for bulk generation — that is Flint's job at
135 tok/s.
