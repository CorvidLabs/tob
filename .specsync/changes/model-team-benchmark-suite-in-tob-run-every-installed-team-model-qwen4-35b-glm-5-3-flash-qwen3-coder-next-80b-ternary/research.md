---
change: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
artifact: research
---

# Research

- REQ-core-53 proved the per-session rate protocol; PiSessionUsageSampler
  already extracts usage.output+reasoning over durationMs from a run's own
  session JSONL; it needs its first production call site here.
- Team roster at run time: Qwen4-35B-A3B (loaded, ~150 tok/s proven), GLM-5.3-
  Flash (loaded; house rule: orchestrator role, never writes product code -
  still measurable on knowledge/orchestration tasks), Qwen3-Coder-Next-80B
  (tokenizer repaired 2026-12-06 after an incomplete download; passed the
  smoke shakedown), Ternary-Bonsai-2.5-27B 2-bit (working agent, ~16-22 tok/s,
  heavy reasoning). DeepSeek deleted 2026-12-06; Inkling-2-Mini retired (it sat
  in the reviewer slot, per Leif, not a coder slot).
- Known quality nit to score: trailing-newline adherence (qwen3-coder missed
  it on the smoke run; REQ-core-53's herdr worker repaired its own).

## Roster plan (Leif, 2026-12-06, pi chat — recorded)

Position map (Leif's words, paraphrased from his chat messages): orchestrator
talks with the human and leads agents; worker/planner talks with the orch and
does the work; coder talks with the worker and writes code; reviewer talks
with orch or workers and reviews worker/coder output; intern is the
experiment seat (any new agent being tried, or a small agent just around).

Proposed roster pending bench results:
- orchestrator: GLM-5.3-Flash (unchanged, top-tier slot)
- worker/planner: Qwen4-35B-A3B (fastest proven, ~150 tok/s)
- coder: Qwen4-35B-A3B (Leif's call: same model for both worker and coder —
  5-6x faster than qwen3-coder's measured ~27 tok/s, full day proven; second
  seat, same weights)
- reviewer: bonsai-2.5-27B (deep, thorough) + Inkling-2-Mini (quick first
  pass); qwen38-reviewer stays as pre-gate checker
- intern: Qwen3-Coder-80B (challenger — must beat Qwen4 on the code-fix tasks
  to take the coder seat; its 262K context may earn a huge-file niche)
- advisor: grok (cloud, unchanged)

First bench missions, in order:
1. Coder race: Qwen4 vs Qwen3-Coder-80B vs bonsai on the code-fix pack.
2. Reviewer race: bonsai vs Inkling vs qwen3-coder on a planted-bug review
   pack (known defects seeded in a diff; catch rate is the score).
3. Full matrix over all installed models on all packs for the strengths table.

Evidence: Leif's chat messages 2026-12-06 — "qwen4 for both worker/planner and
coder?", then "yes" to locking this roster plan into the change; earlier
position-map message defining the five roles; Inkling-2-Mini install approved
("I want you to install Inkling and compare it against Bonsai").
