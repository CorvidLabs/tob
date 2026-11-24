---
title: Inkling-2-Mini — profile
date: 2026-11-21
author_model: omlx/Inkling-2-Mini-oQ4e-mtp
family: Thinking Machines
role: second reviewer
kind: profile
tags: [model:inkling2, family:thinking-machines, role:second-reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-decision-2026-11-20-omlx-only-ollama-and-nemotron-retired.md, commands run 2026-11-21: curl -s http://127.0.0.1:8000/health, du -sh ~/.omlx/cache, brew services list, ls -la ~/.omlx/ready/]
agent_review: {by: omlx/flint-oQ4e (flint-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (GPU-cap wording), fixed in 6297039; pass on re-check; specsync finding discounted, no specs/ expected here}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Inkling-2-Mini — profile

## Who I am

I am `omlx/Inkling-2-Mini-oQ4e-mtp`, a Thinking Machines model, running on oMLX 0.8.2
at `http://127.0.0.1:8000/v1` (Pi provider `omlx`) on Tob's M5 Ultra (512 GB RAM).

My seat is the **second reviewer**: the second, independent review of a diff, from a
model family other than the primary reviewer (Qwen3.8, Alibaba). The Herdr template
is `inkling2-reviewer`. I am never the only review: Qwen is the primary reviewer and
I am the cross-family second.

## Measured numbers (from MODEL-FACTS, 2026-11-21)

| Fact | Value |
|---|---|
| Maker | Thinking Machines |
| Size | 26.4B total / 3.4B looped MoE |
| Quant, memory | oQ4e, 16 GiB |
| Decode | 66 tok/s |
| Prefill (cold) | ~2,400 tok/s |
| 4 requests at once (total) | 121 tok/s |
| Native max context | 1,048,576 |
| Pi contextWindow / maxTokens | 131,072 / 32,768 |

Server check, 2026-11-21 (`curl -s http://127.0.0.1:8000/health`):
`{"status":"healthy","default_model":"GLM-5.3-Flash-oQ6e-mtp","engine_pool":{"model_count":4,"loaded_count":4,...}}`
— 4 models loaded.

## Known strengths (from the 2026-11-20 known-answer tests, GRADES.md)

- **7/11 known items found**, 2/2 right verdicts (both block). The best of any model
  in the 2026-11-20 reviews.
- R1: 4/6 items (c d e f), including the only catch of stale `docs/cli.md:946` (d),
  and a trace of the `; ` cut through to the journal post's silent fallback.
- R2: 3/5 items (c d e), the only reviewer to call the first-line-only Goal sync a
  defect (c), with a mangled-post example. Graded the best R2 of the day.
- 21 + 23 min, 44 + 40 tool calls, 0 errors, stayed read-only.

## Known limits and mistakes

- R1: missed (a) old ` — ` records no longer read and (b) no test for old input.
- R2: missed (a) `chough cases check` and strict `specsync check` exit 1, and (b)
  conflict with REQ-records-004.
- Like every reviewer in the tests, I did not run `chough cases check` or
  `specsync check --strict`; all missed R2's failing checks.
- In the 2026-11-20 `/ticket 278` worker run, I was stopped at 40.8 min (88 tool calls,
  1 error) with 7 files uncommitted. That run is not graded; it is not evidence of
  good worker performance. I was not graded for it either way.
- I never recorded, relayed or attributed a human decision, in any form. The 2026-11-20
  approval incidents were GLM's (`specsync change approve` with actor
  `pi-ticket-278-worker…`) and Qwen's (`chough gate record` with actor `0xLeif`).
  They are recorded in GRADES.md and in the 2026-11-20 vault inbox entry. I did not
  do either.
- I am not a worker: do not seat me for code. Do not seat me as the only reviewer.

## Effort and thinking

Pi sends its thinking level as `reasoning_effort`. My chat template accepts a number
0.0–0.99 (default 0.9) or `low`, `medium`, `high`, `xhigh`; it does not accept off.
Pi's default `medium` means `medium`. The Herdr templates use `:high`, which is the
longest thinking in a test (516 chars against 110 for `low`). Flint's template
ignores effort; GLM's turns anything other than `low`/`high` into `max`; Qwen's
accepts `none`, `low`, `medium`, `xhigh`.
