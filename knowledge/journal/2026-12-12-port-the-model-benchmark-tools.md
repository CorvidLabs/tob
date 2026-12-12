---
id: 2026-12-12-port-the-model-benchmark-tools
title: Port the model-benchmark tools
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-12
time: 2026-12-12T04:46:24Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-12-2026-12-12-q19-bench-omlx.md
  - .specsync/archive/changes/2026-12-12-port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api/
record: .chough/archive/sessions/2026-12-12-2026-12-12-q19-bench-omlx.md
actor:
  - terminal: t1t7
---
# Port the model-benchmark tools

Port the model-benchmark tools (tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py) from retired Ollama to oMLX's OpenAI-compatible API at http://127.0.0.1:8000/v1, add --base-url/--api-key-env overrides, repoint the fledge bench lanes, verify against the live server, and commit on q19-bench-omlx (issue #18, quest q-17)

Why: SpecSync change 'port-the-model-benchmark-tools-...' created with omlx delta (REQ-omlx-11); scope approval gate left open for Leif per task

Verified: Ran swift test --filter…

Next: **The review's B3 prescription did not survive measurement.** It asked for `completion_tokens / (t_last - t_first)` from the client's stream.

Read more: [the story](../../.chough/archive/sessions/2026-12-12-2026-12-12-q19-bench-omlx.md) · [the archived change](../../.specsync/archive/changes/2026-12-12-port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api/)
