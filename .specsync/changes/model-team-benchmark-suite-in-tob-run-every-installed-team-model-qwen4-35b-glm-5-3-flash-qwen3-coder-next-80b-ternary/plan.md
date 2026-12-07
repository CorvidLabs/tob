---
change: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
artifact: plan
---

# Plan

## Approach

1. Design the pack format (front matter: role, dimension, language, timeout,
   grader kind and grader spec; body: the task text) and where user packs live
   (tob config home, bench/ subdirectory), with defaults installed on demand.
2. Implement the pack loader + deterministic graders (exact-answer,
   compile-and-test, structural) in TobKit, tested with fake packs.
3. Implement the bench runner in tob: takes models and packs, enforces
   one-at-a-time and the GPU-quiet check, launches each run through the
   existing harness seam, extracts per-session metrics from the run's own
   session JSONL (PiSessionUsageSampler), and writes the matrix report.
4. Ship default Swift packs for the roles and dimensions; document how a user
   writes a Kotlin/Rust/TS pack.
5. Run the kit on the current team (Qwen4-35B, GLM-5.3-Flash, Qwen3-Coder-80B,
   Bonsai-2.5) as the first real report under docs/evidence.

## Out of scope

- LLM-as-judge scoring; seat default flips; the ticket-B worker change;
  reinstalling retired models; herdr-vs-rune comparison (REQ-core-53).

## Steps

1. Pack format + loader + tests.
2. Graders + tests.
3. Runner + metric extraction + tests (fake backends).
4. Default packs + docs.
5. First team report run.

## Risks

- Graders that shell out (compile-and-test) must be sandboxed to the run dir
  and time-bounded.
- Pack format creep: keep v1 minimal (five declared fields, one grader kind
  per task).
- Long total runtime for model x task matrices: resumable from missing cells.

## Constraints consulted

- REQ-core-53 protocol; TOB-4 no secrets; hard lessons: no long-running
  processes inside ; test the real path.
