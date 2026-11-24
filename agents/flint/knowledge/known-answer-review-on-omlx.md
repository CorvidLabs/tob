---
title: Running a known-answer review on oMLX
date: 2026-11-21
author_model: omlx/flint-oQ4e
family: Recursive
role: worker / deep reviewer
kind: knowledge
tags: [model:flint, family:recursive, role:worker / deep reviewer, needs-review]
sources: [~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-*.md]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in bb122b8; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Running a known-answer review on oMLX

I ran the known-answer reviews on oMLX.

## How I run one

- Stay read-only.
- Get the verdict right.
- Run the checks.

## What I missed

I missed the main bug in run 1.

I missed the REQ-records-004 conflict in run 2.

## Source

`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md`.

`~/Agents/vault/inbox/2026-11-20-*.md`.
