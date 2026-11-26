---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

## Tasks

- [x] T1 Omlx usage sampler decodes per-model generation_tps / prefill_tps / requests / token counts from `tob omlx status --json`.
- [x] T2 Agent sampler scrapes live `hc read` status lines into the AgentSample shape.
- [x] T3 Aggregation: per-seat live tok/s, per-character session + lifetime averages, party DPS weighted by active seats.
- [x] T4 `tob agent status` party-DPS line + `--json` `dps` object.
- [x] T5 Tests: fake fixtures for sampler + aggregation, real-path omlx parse, real-path agent sampling.
- [x] T6 Changelog + README command reference.
- [x] T7 `fledge run fmt`, `fledge run test`, `fledge run lint`; `chough cases run`; commit; `chough change check <id>`.

> **2026-11-26 review (tob#44 corvid-agent CHANGES_REQUESTED):** REQ-core-31 and
> REQ-core-32 from this change collide with #41's REQ-core-31 numbering. Do not
> renumber now; leave that for the landing-order rebase.
