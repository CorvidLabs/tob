---
change: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
artifact: plan
---

# Plan

## Approach

Port each tool's transport from Ollama to the oMLX OpenAI-compatible API, keeping
the per-tool structure and output shape. Each script stays self-contained
(existing style: no shared helper module).

- **bench_tok.py**: `bench()` POSTs `POST /v1/chat/completions` (streaming,
  `max_tokens=256`, `temperature=0.2`, `stream_options.include_usage`), collects
  `choices[0].delta.content`, reads `usage.completion_tokens`/`usage.prompt_tokens`
  from the final chunk, prints `{model}: {n} chars in {dt:.1f}s  ~{n/dt:.0f}
  chars/s  ({tokens} tokens / {tok/s:.0f} tok/s)`; when the server omits usage it
  falls back to the old `chars/4` estimate.
- **bench_models.py**: same transport in `generate()`; coding tasks and the speed
  task unchanged (num_predict → `max_tokens`, defaults 400/300 kept); per-task
  output lines keep the `chars in s (chars/s) -> file` shape, and each result
  line gains the token/tok-s numbers from usage. The dead Ollama `THINKING`
  model set is dropped (oMLX returns reasoning in a separate delta field).
- **bench_cli.py**: the `ollama run` subprocess call is replaced by the same
  transport; the rest (task list, output files, ANSI cleaning, speed line) is
  unchanged.
- All three get `--base-url` (default `http://127.0.0.1:8000/v1`) and
  `--api-key-env` (default `OMLX_API_KEY`); unset/empty env var → no auth header.
  Default model when none is passed: `Qwen4-35B-A3B-oQ6e-mtp` (was `glm4:9b`).
- **fledge.toml**: `bench-models-full` model list repointed to the three live
  oMLX models; descriptions updated (Ollama → oMLX). `bench-models` and `bench`
  lane steps unchanged.

## Out of scope

- No new `tob` subcommand (bench stays a tools/ script, as today).
- No new spec module; the only spec change is the omlx delta (REQ-omlx-11).
- No changes to the Swift sources or the omlx Swift client.
- No Ollama compatibility mode; Ollama is retired.

## Steps

1. Rewrite the transport in the three tools (shared logic duplicated per file).
2. Add `tools/tests/test_bench_omlx.py` (unittest, stdlib only) with fake
   response objects; verify it fails against the old code.
3. Update `fledge.toml` lanes.
4. Verify against the live oMLX server: run one lane and record the output.
5. Run repo checks: `swift test`, `fledge run lint`.
6. Commit on `q19-bench-omlx`.

## Risks

- oMLX streaming may omit `usage` if `stream_options` is dropped — handled by
  the chars/4 fallback and a test pinning the fallback.
- A model id that is not loaded on the server returns an HTTP error — the tools
  fail loudly with a plain message and non-zero exit (no silent pass).
- The live server currently requires an API key; the task's assumption that it
  "accepts keyless" may not hold on this machine — the default (no header) is
  still implemented as specified; verification runs with `--api-key-env`.

## Constraints consulted

- TOB-4 (never print a secret), TOB-5 (local only), TOB-6 (loud failures),
  TOB-9 (tests exercise the real behaviour).
- House rule: never edit requirement text by hand; the delta is applied by
  SpecSync after Leif's scope approval.
