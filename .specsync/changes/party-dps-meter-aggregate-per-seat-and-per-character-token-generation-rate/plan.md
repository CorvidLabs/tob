---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

# Plan — party-dps-meter

## Approach

Implement the approved q-9-7 design as one slice: decode omlx usage.models, scrape
live `hc read` status lines into the AgentSample shape, aggregate per-seat and
per-character token generation rate, and render the party DPS in `tob agent status`
plus a `dps` object in its `--json`.

## Steps

1. Omlx sampler: decode `tob omlx status --json` -> OmlxStatusReport -> usage.models
   -> typed per-model throughput (generation_tps, prefill_tps, requests,
   prompt_tokens, completion_tokens).
2. Agent sampler: scrape live `hc read` status lines into the AgentSample shape.
3. Aggregation: per-seat live generation tok/s weighted by active seats; per
   character session + lifetime averages; party DPS = combined generation tok/s of
   the live seats.
4. Render: `tob agent status` party-DPS line + `--json` `dps` object.
5. Tests with fake fixtures (never a mock server) and a real-path omlx parse test.
6. Changelog entry + README command reference.

## Out of scope

New server endpoints; historical rollups beyond the session; the character / XP
layer (q-10); rook arena rendering beyond the render surface built here.

## Risks

- `tob agent status` is a new command surface; keep TOB-2 (readable output) and
  TOB-9 (tests exercise the real path) satisfied.
- Early-session agent rates lie (prefill dominated); the sampler must not present
  them as generation DPS without a post-prompt-phase judgement.

## Constraints consulted

Leif's approvals (council design approval, 2026-11-26); vault note
`2026-11-24-omlx-agent-telemetry-and-throughput.md`; TOB-2/4/5/6/9; local-only.
