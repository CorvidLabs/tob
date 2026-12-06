# Requirements

## Modified

### REQ-core-2, REQ-core-9, REQ-core-18 (specs/core/requirements.md) and REQ-dash-2 (specs/dashboard/requirements.md)

The live requirement text names the current seats: the orchestra and guide
blocks name DeepSeek V4.1 Flash Coder with Qwen4 and GLM; guide launch
examples use deepseek-worker/deepseek-reviewer/glm53-reviewer; the quest
worker vocabulary is qwen|deepseek|none; the scorecard filter is
GLM/Qwen/DeepSeek.

Acceptance Criteria:
- No live (non-historical) requirement block directs a user to flint-worker, flint-reviewer, flint-writer or flint-oQ4e.
- The renamed blocks match the shipped code's behavior (TobKit orchestra summary, Commands/Quest help, Dashboard scorecard filter).
