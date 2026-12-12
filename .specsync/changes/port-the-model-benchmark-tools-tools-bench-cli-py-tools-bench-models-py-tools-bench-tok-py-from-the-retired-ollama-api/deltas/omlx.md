# omlx delta

## Added

### REQUIREMENT REQ-omlx-11

`tools/bench_cli.py`, `tools/bench_models.py` and `tools/bench_tok.py` SHALL
benchmark models against the oMLX server's OpenAI-compatible API
(`http://127.0.0.1:8000/v1` by default) instead of Ollama. The model list SHALL
come from `GET /v1/models`; generation SHALL use `POST /v1/chat/completions`
(streaming, `stream_options: {include_usage: true}`); token counts SHALL be read
from the response's `usage.prompt_tokens` / `usage.completion_tokens`; tok/s
SHALL be `completion_tokens` divided by the actual elapsed generation time.
Reasoning content (`delta.reasoning_content`) SHALL not be captured as answer
text. Each tool SHALL accept `--base-url <url>` and `--api-key-env <name>`;
when the env var is unset or empty, requests go out unauthenticated. The API key
SHALL never be printed. The fledge lanes `bench-models`, `bench-models-full` and
`bench` SHALL run these tools against the live server and produce numbers.

Acceptance Criteria:
- `python3 tools/bench_tok.py <model>` against the live server prints a line with real token counts and tok/s (not an error).
- `--base-url` and `--api-key-env` override the defaults; with the env var unset no `Authorization` header is sent.
- No Ollama endpoint (`localhost:11434`, `/api/generate`, `/api/chat`) or the `ollama` CLI remains in the three tools.
- `tools/tests/test_bench_omlx.py` fails before the change and passes after; `swift test` stays green.
