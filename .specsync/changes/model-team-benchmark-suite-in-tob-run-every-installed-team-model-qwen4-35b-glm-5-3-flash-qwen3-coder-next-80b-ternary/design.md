---
change: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
artifact: design
---

# Design

- Pack file: markdown with YAML front matter (name, role, dimension, language,
  timeout_seconds, grader: kind + spec) and the task text as the body. User
  packs live at the tob config home under bench-packs/; defaults install there
  on first use, never overwriting user edits.
- Graders (deterministic only): exact-answer (expected final line), compile-
  and-test (a command run in the run dir with a timeout; exit code decides),
  structural (required sections/fields in the artifact).
- Runner: ; sequences one
  seat at a time through the existing harness seam; before each run, the
  GPU-quiet check (no other heavy pi generation in the last N minutes, as in
  REQ-core-53); per run, metrics come from that session's JSONL via
  PiSessionUsageSampler; results append to a matrix report (markdown).
- Language parameterization: packs declare language; compile-and-test graders
  name the command (swiftc, kotlinc, rustc, tsc...) so any toolchain works.
