---
change: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate
---

## Testing

- Unit / fake fixtures: the aggregation runs over fake omlx usage objects and
  fake AgentSamples (never a mock server).
- Real path (TOB-9): the omlx decode runs through the real `OmlxStatusReport` ->
  `OmlxUsage` decoding of the `tob omlx status --json` payload.
- Real path (TOB-9): agent sampling reads a real `hc read` status line shape through
  a fake process result where no live terminal is available in CI.
- Full gate: `fledge run fmt`, `fledge run test`, `fledge run lint`, `chough cases
  run`, then `chough change check <id> --no-commit`.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-31 | `swift test` (TobKitTests) `PartyDpsTests`: `testPartyDpsCombinesLiveSeats` (live seats summed into `combinedGenerationTps`, non-generating seats skipped), `testPartyDpsAveragesPerCharacter` (per-character session/lifetime mean), `testRenderPartyDpsTextAndJSON` (text line + `dps` JSON); real-path run of the built binary `tob agent status` (text line + `tob agent status --json` `dps` object, both exit 0). |
| REQ-core-32 | `testTobModelDpsMapsOmlxUsageModel` (fake `OmlxUsageModel` → `TobModelDps`) and `testOmlxUsageDecodeRealPathReadsPerModelGenerationTps` (real-path JSONDecoder decode of a `usage.models[]` payload → per-model `generation_tps`). |