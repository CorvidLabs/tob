---
id: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
state: approved
type: feature
base_commit: 2d1ecac1df80ee9b21c1884ef98c745024368830
---

# Model-team benchmark suite in tob: run every installed team model (Qwen4-35B, GLM-5.3-Flash, Qwen3-Coder-Next-80B, Ternary-Bonsai-2.5-27B) through the same three agent tasks with the same protocol as REQ-core-53 (same task text, same timeout, one seat at a time, temporary seats file, per-session tok/s from the session's own JSONL, errored-tool-call counts, correctness and format-adherence verdicts) and write one report table so the team knows what each model is good at. Runs happen only when the GPU is otherwise quiet; the real seats config is untouched.

## Intent

Model-team benchmark suite in tob: run every installed team model (Qwen4-35B, GLM-5.3-Flash, Qwen3-Coder-Next-80B, Ternary-Bonsai-2.5-27B) through the same three agent tasks with the same protocol as REQ-core-53 (same task text, same timeout, one seat at a time, temporary seats file, per-session tok/s from the session's own JSONL, errored-tool-call counts, correctness and format-adherence verdicts) and write one report table so the team knows what each model is good at. Runs happen only when the GPU is otherwise quiet; the real seats config is untouched.

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- 1. tob gains a bench kit feature: task packs are data (markdown/config files) a user can add, edit, and select - not hardcoded prompts. 2. Each task in a pack declares: role (orchestrator, worker, coder, reviewer), dimension (orchestration, knowledge, SDLC, ADLC, custom tools), language (Swift by default; a user may supply Kotlin, Rust, TypeScript, or any other language pack), the task text, a timeout, and a deterministic grader (exact answer, compile-and-test pass, or structural checks - no LLM judging required for scoring). 3. tob ships default packs covering the declared dimensions and roles for Swift, and running the bench on any model set uses the REQ-core-53 protocol: same task text and timeout per task, one seat at a time, temporary seats files, per-session tok/s from each run's own pi session JSONL, tool-call and errored-tool counts, GPU-quiet check before each run. 4. The report is a model x task matrix with a per-model strengths summary; failures are recorded honestly, never skipped. 5. A user can run the kit entirely on their own packs and languages without touching tob source. 6. The real seats config is byte-identical before and after a bench run. 7. Tests pin: pack parsing, grader scoring, protocol sequencing (one at a time), and metric extraction.

## No-spec Rationale

Not applicable
