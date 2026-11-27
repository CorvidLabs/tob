# Design — party-dps-meter

Follows the approved q-9-7 design (council, 2026-11-26). This slice is its first
implementation; no design change.

- Sampler: decode `tob omlx status --json` into OmlxStatusReport, read
  `usage.models[]` -> per-model generation_tps / prefill_tps / requests /
  prompt_tokens / completion_tokens.
- Agent sample: scrape live `hc read` status lines into the q-9-1 AgentSample
  shape (terminal, name, template, model, tok/s, tokens, gpu%).
- Aggregation: per-seat live generation tok/s weighted by active seats; per
  character session and lifetime averages; party DPS = combined generation tok/s
  of the party's live seats.
- Render: `tob agent status` gains a party-DPS line (combined generation tok/s of
  the live seats plus per-character average tok/s, session + lifetime); `--json`
  gains a `dps` object.

Out of scope: new server endpoints; historical rollups beyond the session;
character / XP layer (q-10); rook arena rendering.
