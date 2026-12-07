---
change: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
artifact: tasks
---

# Tasks

- [ ] T1: Pack format + user-pack loader (config home bench/ directory) + tests.
- [ ] T2: Deterministic graders (exact answer, compile-and-test, structural) + tests.
- [ ] T3: Bench runner in tob: model set x packs, one-at-a-time sequencing,
  GPU-quiet check, per-session metric extraction, matrix report + tests.
- [ ] T4: Default Swift packs for orchestrator/worker/coder/reviewer across
  orchestration, knowledge, SDLC, ADLC, custom tools; user-pack docs for
  other languages.
- [ ] T5: First team report run (Qwen4-35B, GLM-5.3-Flash, Qwen3-Coder-80B,
  Bonsai-2.5) under docs/evidence; real tob.toml md5 unchanged.
