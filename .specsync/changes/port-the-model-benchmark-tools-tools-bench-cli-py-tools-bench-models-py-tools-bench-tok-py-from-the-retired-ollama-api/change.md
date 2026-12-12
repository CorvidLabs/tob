---
id: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
state: verifying
type: feature
base_commit: 747d35facd9523fd1adc14e9e1ae069446c347ec
---

# Port the model-benchmark tools (tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py) from the retired Ollama API to oMLX's OpenAI-compatible API at http://127.0.0.1:8000/v1: model list from GET /v1/models, generation via POST /v1/chat/completions, token counts from usage fields, tok/s from completion_tokens over actual elapsed generation time, plus --base-url and --api-key-env overrides and repointed fledge bench lanes (issue #18, q-17)

## Intent

Port the model-benchmark tools (tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py) from the retired Ollama API to oMLX's OpenAI-compatible API at http://127.0.0.1:8000/v1: model list from GET /v1/models, generation via POST /v1/chat/completions, token counts from usage fields, tok/s from completion_tokens over actual elapsed generation time, plus --base-url and --api-key-env overrides and repointed fledge bench lanes (issue #18, q-17)

## Affected Canonical Specs

- `omlx`

## Acceptance Criteria

- The three tools talk to oMLX's OpenAI-compatible API (GET /v1/models, POST /v1/chat/completions) instead of Ollama, report char counts, real token counts from usage fields (prompt_tokens/completion_tokens) and tok/s as completion_tokens over actual elapsed generation time; --base-url and --api-key-env work and the default sends no auth header; the fledge bench-models, bench-models-full and bench lanes run against the live server and produce numbers; new unit tests fail before the change and pass after; swift test stays green.

## No-spec Rationale

Not applicable
