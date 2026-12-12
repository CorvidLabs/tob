---
change: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
artifact: testing
---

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
| REQ-omlx-11 | tools/tests/test_bench_omlx.py 50 unit tests green (swift test 767/1skip/0, fledge run lint clean, all exit 0, 2026-12-12, review round 1); live against http://127.0.0.1:8000/v1: `python3 tools/bench_tok.py` per model → GLM-5.3-Flash-oQ4e-mtp '34 tokens / 75.5 tok/s server', Qwen4-35B-A3B-oQ6e-mtp '11 tokens / 155.9 tok/s server', Ternary-Bonsai-2.5-27B-mlx-2bit '43 tokens / 57.4 tok/s server', each exit 0. Four cases in .chough/cases/omlx.bench-omlx.cases.toml pass under `chough cases run --environment local`. `specsync check --strict` is red before and after this change identically (pre-existing duplicate spec ownership on Sources/tob/Commands/Omlx.swift, #130) |

## Repo checks

- `swift test` — must stay green (no Swift touched).
- `fledge run lint` — `python3 tools/lint_limits.py` must exit 0 for the new
  files.
