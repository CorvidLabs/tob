---
id: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
state: verifying
type: feature
base_commit: 2f1480468f93312636786900cfff2b9fe97b993b
---

# Swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder

## Intent

swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder

## Affected Canonical Specs

- `core`
- `dashboard`

## Acceptance Criteria

- a fresh tob onboard writes a roster whose worker seat is deepseek (template deepseek-worker, model omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX) and whose reviewer seat resolves Qwen4; no shipped code, template or current-seat doc row directs a user to flint-worker, flint-reviewer, flint-writer or omlx/flint-oQ4e; the onboard templates still load through the strict ProviderRegistry and every roster seat resolves

## No-spec Rationale

Not applicable
