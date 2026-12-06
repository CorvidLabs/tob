---
change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
artifact: requirements
---

# Requirements

## Modified

### REQ-core-43 (specs/core/requirements.md)

The fresh-Mac roster seats the worker and deep reviewer on the current local
coder model (DeepSeek V4.1 Flash Coder), the reviewer and checker on Qwen4,
the orchestrator on GLM; no retired model is named by what onboard writes.

Acceptance Criteria:
- A fresh `tob onboard` writes a roster whose worker seat is `deepseek` (template `deepseek-worker`, model `omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX`) and whose reviewer seat resolves Qwen4.
- The onboard seats and providers templates still load through the strict `ProviderRegistry.load`, and every roster seat resolves (test).
- No shipped code, template, help text, or current-seat doc row directs a user to `flint-worker`, `flint-reviewer`, `flint-writer` or `omlx/flint-oQ4e`.
