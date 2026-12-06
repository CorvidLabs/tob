---
id: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
state: verifying
type: feature
base_commit: e345ee08155cfedf831132302c5bfacbd6a93050
---

# Fair harness bench: run Herdr and Rune one at a time on the same model, task and timeout with a temporary seats file; record per-session tok/s, done/elapsed, malformed tool calls; fix the rune tok/s sampler if the session has no per-session rate; report both results and stop before any default switch

## Intent

Fair harness bench: run Herdr and Rune one at a time on the same model, task and timeout with a temporary seats file; record per-session tok/s, done/elapsed, malformed tool calls; fix the rune tok/s sampler if the session has no per-session rate; report both results and stop before any default switch

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Bench report exists with one row per backend (herdr, rune): done or not, elapsed seconds, tok/s measured from that session itself (not the oMLX machine-wide counter), and whether any malformed tool call occurred. Same model, same task, same timeout, one seat at a time, temporary seats file, the real seats config untouched. If the rune session has no per-session rate, the sampler is fixed first and the report says so.

## No-spec Rationale

Not applicable
