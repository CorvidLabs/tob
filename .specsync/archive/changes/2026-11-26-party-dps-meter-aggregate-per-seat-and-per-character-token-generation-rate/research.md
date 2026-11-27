# Research — party-dps-meter

- `Sources/TobKit/Omlx.swift`: OmlxStatusReport -> usage -> OmlxUsage.models
  ([OmlxUsageModel]: model_id, requests, prompt_tokens, completion_tokens,
  cached_tokens, prefill_seconds, generation_seconds, generation_tps, prefill_tps).
- `Sources/TobKit/Dashboard.swift`: DashboardCollector.agents() runs `hc ls` and
  keeps terminals whose state is working / idle / blocked; DashboardAgent carries
  address / name / agent / state / cwd.
- Vault note `2026-11-24-omlx-agent-telemetry-and-throughput.md`: per-agent tok/s
  is in the live `hc read` status line; server-side `tob omlx status --json` gives
  model-side throughput but not per-agent rates; early-session rates lie (prefill
  dominated), judge by rate after the prompt phase or by the U/R split.
- `tob agent status` does not exist yet in this checkout; the q-9-1 AgentSample
  scraper and the agent-status aggregation surface are built as part of this quest
  track.
- No existing REQ in specs/core/requirements.md covers agent-status aggregation;
  the change therefore adds its own requirements (REQ-core-26 and above) through
  the approved delta.
