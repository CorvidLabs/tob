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
