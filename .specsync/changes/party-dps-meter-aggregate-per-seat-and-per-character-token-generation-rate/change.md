---
id: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
state: verifying
type: feature
base_commit: 8df3e203d9c509a7e2354a6df0461ce0701816d5
---

# Party DPS meter: aggregate per-seat and per-character token generation rate

## Intent

Party DPS meter: aggregate per-seat and per-character token generation rate

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Adds a `dps` object to `tob agent status --json`: per-seat generation tok/s sampled from live hc terminals, per-character session and lifetime token averages, and a party DPS figure equal to the combined generation tok/s of the party live seats.
Adds a party-DPS line to `tob agent status`: combined generation tok/s of the party live seats plus each character average tok/s (session and lifetime).
The oMLX usage sampler decodes per-model generation_tps, prefill_tps, requests, prompt_tokens and completion_tokens from `tob omlx status --json` and feeds the aggregation.
Tests cover the sampler with fake fixtures, the aggregation with fake seats, and the oMLX decode through the real parse path; they pass with the change and fail without it.

## No-spec Rationale

Not applicable
