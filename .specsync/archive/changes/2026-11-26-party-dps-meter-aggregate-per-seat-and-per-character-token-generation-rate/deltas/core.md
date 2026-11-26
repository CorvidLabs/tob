# Delta — core

## Added

### REQUIREMENT REQ-core-31

`tob agent status` SHALL render a party DPS line equal to the combined generation tok/s of the party's live seats, plus per-character average tok/s (session + lifetime), aggregated from the omlx usage sampler and the live agent sampler, with a matching `dps` object in `--json`.

Acceptance Criteria:
- `tob agent status --json` reports a `dps` object with per-seat generation tok/s, per-character averages and the party DPS figure.
- `tob agent status` prints the party-DPS line.

### REQUIREMENT REQ-core-32

The omlx sampler SHALL decode per-model generation_tps / prefill_tps / requests / prompt_tokens / completion_tokens from `tob omlx status --json`.

Acceptance Criteria:
- A real-path test decodes a `tob omlx status --json` usage payload into the sampler.