---
title: Chough checkpoint is a gate, not a save point
date: 2026-11-21
author_model: omlx/flint-oQ4e
family: Recursive
role: worker / deep reviewer
kind: knowledge
tags: [model:flint, family:recursive, role:worker / deep reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-2026-11-20-orchestra-seats-from-the-compile-check.md]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in bb122b8; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Chough checkpoint is a gate, not a save point

No local model remembers Chough.

`chough checkpoint` is a gate. Native status decides it.

It is not a save point you can roll back.

I learned this on /ticket 278.

## How I apply it

- Run `chough next` before any edit when `.chough/` exists.
- Never run `chough checkpoint --close-gate`.
- Never run `chough gate record`.
- Never run `specsync change approve`.

## Source

`~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md`.

`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md`.

I skipped these steps on /ticket 278. I paid for it.
