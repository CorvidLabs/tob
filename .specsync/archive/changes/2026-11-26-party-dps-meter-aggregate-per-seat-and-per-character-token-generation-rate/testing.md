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
- Live-sweep regression fix (2026-11-26): the seat filter read the terminal's
  `state` field (liveness: `live`/`finished`) instead of the activity field `status`
  (`working`/`idle`/`blocked`), so every live seat was dropped and the party DPS
  printed 0.00 across 0 seats while 3 workers were building; the fix skips only
  `state == "finished"` and gates activity on `status`. Regression test
  `testLiveSamplesParseRealHcListing` (real `hc` on this Mac) added; suite went
  151 → 152 tests, 152/152 green; live demo then reported 14.00 tok/s across 2 seats.
  The `hc` executable is no longer hardcoded (TOB_HC env or PATH).
- Primary-review fixes (2026-11-26): finding 1 (hcBinary) fixed centrally in
  `TobKit.hcBinary` (TOB_HC -> PATH -> ~/.local/bin/hc); finding 2 added the fixture
  regression test `testSeatFilterKeepsLiveSeatWithWorkingStatus` behind an injected
  `take` closure seam on `AgentSampler` that reproduces the state live + status
  working listing shape; finding 3 surfaces a stderr diagnostic when `hc ls` exits
  non-zero instead of silently returning no seats. Suite: 153 tests, 153/153 green.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-31 | `swift test` (TobKitTests) `PartyDpsTests`: `testPartyDpsCombinesLiveSeats` (live seats summed into `combinedGenerationTps`, non-generating seats skipped), `testPartyDpsAveragesPerCharacter` (per-character session/lifetime mean), `testRenderPartyDpsTextAndJSON` (text line + `dps` JSON); real-path run of the built binary `tob agent status` (text line + `tob agent status --json` `dps` object, both exit 0). |
| REQ-core-32 | `testTobModelDpsMapsOmlxUsageModel` (fake `OmlxUsageModel` → `TobModelDps`) and `testOmlxUsageDecodeRealPathReadsPerModelGenerationTps` (real-path JSONDecoder decode of a `usage.models[]` payload → per-model `generation_tps`). |
