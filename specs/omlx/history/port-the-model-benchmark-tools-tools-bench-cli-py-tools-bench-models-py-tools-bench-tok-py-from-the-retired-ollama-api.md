---
change: "port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api"
date: 2026-12-12
---

Port the model-benchmark tools (tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py) from the retired Ollama API to oMLX's OpenAI-compatible API at http://127.0.0.1:8000/v1: model list from GET /v1/models, generation via POST /v1/chat/completions, token counts from usage fields, tok/s from completion_tokens over actual elapsed generation time, plus --base-url and --api-key-env overrides and repointed fledge bench lanes (issue #18, q-17)
