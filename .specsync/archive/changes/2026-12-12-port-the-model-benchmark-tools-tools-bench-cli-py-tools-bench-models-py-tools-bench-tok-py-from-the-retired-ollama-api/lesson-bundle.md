# Lesson bundle: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Port the model-benchmark tools (tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py) from the retired Ollama API to oMLX's OpenAI-compatible API at http://127.0.0.1:8000/v1: model list from GET /v1/models, generation via POST /v1/chat/completions, token counts from usage fields, tok/s from completion_tokens over actual elapsed generation time, plus --base-url and --api-key-env overrides and repointed fledge bench lanes (issue #18, q-17)
- **Kind**: Feature
- **Specs**: omlx
- **Paths**: tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py, tools/tests/test_bench_omlx.py, fledge.toml
- **Acceptance**: The three tools talk to oMLX's OpenAI-compatible API (GET /v1/models, POST /v1/chat/completions) instead of Ollama, report char counts, real token counts from usage fields (prompt_tokens/completion_tokens) and tok/s as completion_tokens over actual elapsed generation time; --base-url and --api-key-env work and the default sends no auth header; the fledge bench-models, bench-models-full and bench lanes run against the live server and produce numbers; new unit tests fail before the change and pass after; swift test stays green.

## Evidence

- Verification commit: `ec94e5f5589a3d2ec2e20827ce03a1f5a0be2559`
- Base commit: `747d35facd9523fd1adc14e9e1ae069446c347ec`
- Verified by: `specsync check --spec omlx`

## From the change's context.md

# Context

Issue #18 (quest q-17, reopened): the model-benchmark tools target Ollama, which
was retired 2026-11-20. All three — `tools/bench_cli.py` (ran `ollama run` via
subprocess), `tools/bench_models.py` and `tools/bench_tok.py` (POST to
`localhost:11434/api/chat` and `/api/generate`) — are dead: the Ollama server no
longer exists on this machine.

The replacement target is the oMLX server, which already serves this Mac's model
team: an OpenAI-compatible API at `http://127.0.0.1:8000/v1` (the same base the
`tob omlx` client uses, see REQ-omlx-1/REQ-omlx-5). Live-probed 2026-12-12:
`GET /v1/models` returns `{"object": "list", "data": [{"id": ...}]}`;
`POST /v1/chat/completions` with `stream: true, stream_options: {include_usage:
true}` streams SSE lines `data: {...}` (content in `choices[0].delta.content`,
reasoning in `choices[0].delta.reasoning_content`, which must not be captured as
answer text) and the final chunk carries `usage` with `prompt_tokens` and
`completion_tokens`. The server requires a Bearer API key unless configured
keyless; the key must never be printed (TOB-4).

## Constraints

- Python stays Python: these are standalone scripts in `tools/` (no test
  infrastructure for Python in the repo; house rule allows Python where the
  ecosystem requires it, and these already are).
- No secrets in code, output, or records: the key is read from an env var name
  given via `--api-key-env` (default `OMLX_API_KEY`, the convention of REQ-omlx-5),
  sent only as the `Authorization: Bearer` header; if the env var is unset, no
  auth header is sent.
- The three tools are not covered by any spec module's `source_dirs`; this change
  adds one requirement to the omlx module (the module that owns oMLX-server
  clients) via the delta below.
- The fledge `bench-models`, `bench-models-full` and `bench` lanes are repointed
  only where their arguments change (the model list: Ollama names → live oMLX
  model ids).
- Output shape stays close to the current one so anything reading the bench
  output keeps working: per-task `chars in s (chars/s)` lines, a speed line,
  plus token counts and tok/s from the usage fields.

## From the change's testing.md

# Testing

## Unit tests (`tools/tests/test_bench_omlx.py`, stdlib `unittest`)

The three tools are standalone scripts, so they are imported from the `tools/`
directory via `importlib`. The network layer is a thin function over
`urllib.request`; the tests drive the real handler functions with **fake
response objects** (an object whose iteration yields the exact SSE lines the
live server sends — captured 2026-12-12 from the oMLX server) and a fake
`urlopen` for the auth-header checks. No mock server, no RPC harness.

Cases:

1. `test_build_payload_uses_chat_completions` — payload has `model`,
   `messages` (one user message), `stream: True`,
   `stream_options: {"include_usage": True}`, `max_tokens`, `temperature`
   (bench_tok: 256/0.2; bench_models: 400/0.2).
2. `test_stream_chunks_collects_content_only` — a fake SSE response carrying
   `reasoning_content` deltas plus content deltas and a final usage chunk
   yields only the content text and the usage dict (reasoning not captured).
3. `test_usage_missing_falls_back_to_estimate` — a response without a usage
   chunk yields `None` usage; the printed line uses the old `chars/4` estimate
   (old-input compatibility).
4. `test_tok_s_from_completion_tokens` — tok/s equals `completion_tokens / dt`
   for a fake measured elapsed time.
5. `test_auth_header_from_env_var` — with the env var set, the request carries
   `Authorization: Bearer <key>`; with it unset, no `Authorization` header.
   The key value never appears in any output line.
6. `test_base_url_default_and_override` — default base URL is
   `http://127.0.0.1:8000/v1`; `--base-url` overrides it.
7. `test_bench_tok_output_shape` — `bench()` printed line matches
   `<model>: N chars in Xs  ~C chars/s  (T tokens / S tok/s)` and the numbers
   are the fake usage values.
8. `test_bench_models_generate_returns_text_and_time` — the real `generate()`
   with a fake response returns the joined content and a positive elapsed time.
9. `test_bench_cli_run_uses_api_not_ollama` — `bench_cli.run()` with a fake
   transport returns the answer text (ANSI-cleaned, thinking-marker stripped)
   and a positive elapsed time; the old `ollama` subprocess path is gone.

Run: `python3 tools/tests/test_bench_omlx.py` (or `python3 -m unittest
tools.tests.test_bench_omlx` from the repo root is not set up — run the file
directly).

## Live verification

- `python3 tools/bench_cli.py GLM-5.3-Flash-oQ4e-mtp --api-key-env OMLX_API_KEY`
  (or the `fledge run bench-models` lane with the env var set): must print the
  per-model sections with char and token numbers, not errors. Measured
  2026-12-12 after review round 1: the tools need `OMLX_API_KEY` in the
  environment (the fledge lanes do not set it) and both endpoints return 401
  without it; with it, `bench_tok.py` prints a server-measured rate for all
  three loaded models, while the coding tasks exhaust their token cap on
  reasoning for every reasoning model on the server, which the tools now
  report as a named failure with no artifact written.

## Requirement evidence

| REQ | Evidence |
|---|---|
| REQ-omlx-11 | tools/tests/test_bench_omlx.py 54 unit tests green (swift test 767/1skip/0, fledge run lint clean, all exit 0, 2026-12-12, review round 1); live against http://127.0.0.1:8000/v1: `python3 tools/bench_tok.py` per model → GLM-5.3-Flash-oQ4e-mtp '34 tokens / 75.5 tok/s server', Qwen4-35B-A3B-oQ6e-mtp '11 tokens / 155.9 tok/s server', Ternary-Bonsai-2.5-27B-mlx-2bit '43 tokens / 57.4 tok/s server', each exit 0. Four cases in .chough/cases/omlx.bench-omlx.cases.toml pass under `chough cases run --environment local`. `specsync check --strict` is red before and after this change identically (pre-existing duplicate spec ownership on Sources/tob/Commands/Omlx.swift, #130) |

## Repo checks

- `swift test` — must stay green (no Swift touched).
- `fledge run lint` — `python3 tools/lint_limits.py` must exit 0 for the new
  files.

## Where these lessons go

- `specs/omlx/context.md`
