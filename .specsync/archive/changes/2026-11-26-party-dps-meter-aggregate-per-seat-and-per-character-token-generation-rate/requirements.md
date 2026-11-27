---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

## Requirements

R1 (Party DPS): `tob agent status` SHALL render a party DPS line equal to the combined generation tok/s of the party's live seats, plus per-character average tok/s (session + lifetime).

R2 (JSON contract): the `dps` object SHALL be present in `tob agent status --json`.

R3 (Sampler): the omlx sampler SHALL decode per-model generation_tps / prefill_tps / requests / prompt_tokens / completion_tokens from `tob omlx status --json`.

R4 (Agent sample): the agent sampler SHALL produce the q-9-1 AgentSample shape (terminal, name, template, model, tok/s, tokens, gpu%) from live `hc read` status lines.

R5 (Tests): tests SHALL cover the sampler with fake fixtures and the omlx parse through the real decode path (TOB-9).
