---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

## Tasks

- [ ] T1 Omlx usage sampler decodes per-model generation_tps / prefill_tps / requests / token counts from `tob omlx status --json`.
- [ ] T2 Agent sampler scrapes live `hc read` status lines into the AgentSample shape.
- [ ] T3 Aggregation: per-seat live tok/s, per-character session + lifetime averages, party DPS weighted by active seats.
- [ ] T4 `tob agent status` party-DPS line + `--json` `dps` object.
- [ ] T5 Tests: fake fixtures for sampler + aggregation, real-path omlx parse, real-path agent sampling.
- [ ] T6 Changelog + README command reference.
- [ ] T7 `fledge run fmt`, `fledge run test`, `fledge run lint`; `chough cases run`; commit; `chough change check <id>`.