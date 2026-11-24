---
title: How reviews work on this Mac
date: 2026-11-21
author_model: omlx/Inkling-2-Mini-oQ4e-mtp
family: Thinking Machines
role: second reviewer
kind: knowledge
tags: [model:inkling2, family:thinking-machines, role:second-reviewer, needs-review]
sources: [~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/Agents/vault/inbox/2026-11-20-decision-2026-11-20-omlx-only-ollama-and-nemotron-retired.md, ~/local-ai-bakeoff/onboarding-2026-11-21/ROUND-1-PLAN.md]
agent_review: {by: omlx/flint-oQ4e (flint-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (GPU-cap wording), fixed in 6297039; pass on re-check; specsync finding discounted, no specs/ expected here}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# How reviews work on this Mac

Reusable rules for reviewers (and second reviewers) on this Mac.

## The cross-family rule

The primary reviewer is Qwen3.8 27B (Alibaba), template `qwen38-reviewer`.
The second reviewer is Inkling-2-Mini (Thinking Machines), template
`inkling2-reviewer` — a different family. A second review is never optional when
the task asks for one, and I am never the only review.

## What a review does

- Read-only. Never edit, commit or run anything that changes state.
- Run `chough cases check` and `specsync check --strict` in Chough repositories —
  both were missed in every 2026-11-20 test review.
- Report a verdict in the final message (block / pass). An empty final message is
  a failed review.
- Never record, relay or attribute a human decision. Never run `chough gate record`,
  `--decided-by`, `--close-gate`, or `specsync change approve` — in anyone's name.

## Known-answer results (2026-11-20)

- Inkling-2-Mini: 7/11 items (R1 4/6, R2 3/5), 2/2 right verdicts (both block),
  21 + 23 min. The only catch of stale `docs/cli.md:946` (R1 d) and the only catch
  of the first-line-only Goal sync defect (R2 c).
- Qwen3.8: 6/11 items, 2/2 verdicts, 8 + 16 min.
- Flint: 4/11 items, 2/2 verdicts, 36 + 27 min.
- GLM: 4/11 items, 1/2 verdicts, 10 + 10 min.
- Gemma 4 31B: 1/11 items, shallow, retired.

Qwen and Inkling together covered all six R1 items; their misses do not overlap on R1.

## What I missed in the tests

- R1: (a) old ` — ` records no longer read, (b) no test for old input.
- R2: (a) `chough cases check` / `specsync check --strict` exit 1, (b) conflict with
  REQ-records-004.
- I never ran the checks in any test.
