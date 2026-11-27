# Lesson bundle: party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party DPS meter: aggregate per-seat and per-character token generation rate
- **Kind**: Feature
- **Specs**: core
- **Paths**: tob
- **Acceptance**: Adds a `dps` object to `tob agent status --json`: per-seat generation tok/s sampled from live hc terminals, per-character session and lifetime token averages, and a party DPS figure equal to the combined generation tok/s of the party live seats.
Adds a party-DPS line to `tob agent status`: combined generation tok/s of the party live seats plus each character average tok/s (session and lifetime).
The oMLX usage sampler decodes per-model generation_tps, prefill_tps, requests, prompt_tokens and completion_tokens from `tob omlx status --json` and feeds the aggregation.
Tests cover the sampler with fake fixtures, the aggregation with fake seats, and the oMLX decode through the real parse path; they pass with the change and fail without it.

## Evidence

- Verification commit: `6e5d3dbd18486d5c7d8e104a976dc570ec0770cf`
- Base commit: `8df3e203d9c509a7e2354a6df0461ce0701816d5`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context — party-dps-meter

Leif's party tok/s request, quest q-9-7 (sub q-9-7): `tob agent status` should aggregate token generation rate across the local model team into one party DPS figure, instead of reading each Herdr terminal's tok/s off `hc read` by hand.

What led here: the 2026-11-24 overnight pool observation and the vault note `2026-11-24-omlx-agent-telemetry-and-throughput.md`.

How it was noticed: Leif asked for a party DPS meter; the design was approved by the council in the q-9-7 design round (2026-11-26).

What a resuming session needs to know: the sampler reads omlx usage.models, the agent sampler reads live `hc read` lines into the AgentSample shape, and the aggregation weights seats by active seats.

Constraints: TOB-2 (stable output), TOB-4 (never print a secret), TOB-5 (local only), TOB-6 (plain failures), TOB-9 (tests exercise the real path).

## From the change's design.md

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

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
