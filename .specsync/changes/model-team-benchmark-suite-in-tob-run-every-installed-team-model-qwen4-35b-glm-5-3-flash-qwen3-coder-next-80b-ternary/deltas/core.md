# Delta - core

## Added

### REQUIREMENT REQ-core-55

tob SHALL provide a customizable model bench kit: task packs stored as data
(markdown/config files) that a user can add, edit and select, where each task
declares its role (orchestrator, worker, coder, reviewer), its dimension
(orchestration, knowledge, SDLC, ADLC, custom tools), its language (Swift by
default; user-supplied packs may target Kotlin, Rust, TypeScript or any other
language), its task text, timeout, and a deterministic grader (exact answer,
compile-and-test pass, or structural checks - scoring never requires an LLM
judge). Running the bench on a chosen model set SHALL follow the REQ-core-53
protocol: the same task text and timeout per task, one seat at a time, from
temporary seats files, with per-session tok/s from each run's own pi session
JSONL, tool-call and errored-tool counts, and a GPU-quiet check before each
run. The report SHALL be a model x task matrix with a per-model strengths
summary; failures SHALL be recorded honestly, never skipped. A user SHALL be
able to run the kit entirely on their own packs and languages without touching
tob source, and the real seats configuration SHALL NOT be modified by a run.

Acceptance Criteria:
- Default packs ship covering the declared roles and dimensions for Swift.
- Pack parsing honors user packs from the tob config home; a user pack runs
  end to end without tob source changes.
- Grader scoring is deterministic and tested; each cell reports done, wall,
  session tok/s (provenance stated), tool calls, errored tools, correctness,
  format adherence.
- One-at-a-time sequencing and the GPU-quiet check are tested.
- Model x task matrix report with strengths summary is produced.
- Failures recorded; real seats config byte-identical after runs.
