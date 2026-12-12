---
change: port-the-model-benchmark-tools-tools-bench-cli-py-tools-bench-models-py-tools-bench-tok-py-from-the-retired-ollama-api
artifact: docs
---

# Docs

- `fledge.toml`: descriptions of the `bench-models`, `bench-models-full` and
  `bench` lanes updated from Ollama to oMLX; `bench-models-full` model list
  repointed to the three live oMLX model ids
  (`GLM-5.3-Flash-oQ4e-mtp Qwen4-35B-A3B-oQ6e-mtp Ternary-Bonsai-2.5-27B-mlx-2bit`).
- Tool docstrings updated to describe the oMLX API instead of Ollama.
- No README or other docs reference the bench tools' Ollama endpoint (checked
  by grep before writing).
