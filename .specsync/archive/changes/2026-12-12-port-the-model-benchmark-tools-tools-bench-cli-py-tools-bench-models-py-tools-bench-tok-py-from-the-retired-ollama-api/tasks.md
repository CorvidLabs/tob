---
change: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
artifact: tasks
---

# Tasks

1. **Port `tools/bench_tok.py`** — replace `/api/generate` with `POST /v1/chat/completions`
   (streaming, `stream_options.include_usage`); token counts from
   `usage.prompt_tokens`/`usage.completion_tokens`; tok/s = `completion_tokens` /
   elapsed generation time; add `--base-url` and `--api-key-env`; keep the output
   line shape (chars/s, tokens, tok/s).
2. **Port `tools/bench_models.py`** — replace `/api/chat` + `/api/generate`
   fallback with `POST /v1/chat/completions`; `num_predict` → `max_tokens`; drop
   the dead Ollama `THINKING` set; report usage tokens + tok/s alongside the
   existing chars lines; add `--base-url` and `--api-key-env`.
3. **Port `tools/bench_cli.py`** — replace the `ollama run` subprocess with
   `POST /v1/chat/completions`; keep task list, output files, ANSI cleaning and
   output lines; add `--base-url` and `--api-key-env`.
4. **Add `tools/tests/test_bench_omlx.py`** — stdlib unittest against the real
   functions with fake response objects: payload shape, SSE parsing, usage
   extraction, tok/s math, auth header presence/absence, default base URL,
   output line format. Fails before the change, passes after.
5. **Repoint `fledge.toml`** — `bench-models-full` to the three live oMLX model
   ids; update the Ollama descriptions of the `bench-models`,
   `bench-models-full` and `bench` lanes.
6. **Verify against the live oMLX server** — run the `bench-models` lane (or
   equivalent command) with `--api-key-env`, record the real output; the bench
   must produce numbers, not errors.
7. **Run repo checks** — `swift test` (no Swift touched; must stay green),
   `fledge run lint`.
8. **Commit** on `q19-bench-omlx` with an honest message; do not push, PR or merge.
