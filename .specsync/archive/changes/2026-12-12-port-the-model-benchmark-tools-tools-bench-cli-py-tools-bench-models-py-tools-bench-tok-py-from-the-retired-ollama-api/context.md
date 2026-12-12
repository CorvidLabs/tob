---
change: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
artifact: context
---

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
