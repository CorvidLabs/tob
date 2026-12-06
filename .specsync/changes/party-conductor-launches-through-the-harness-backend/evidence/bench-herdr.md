# Bench report — herdr backend

- **Change:** party-conductor-launches-through-the-harness-backend
- **Date:** 2026-12-06 (UTC)
- **Backend:** `herdr` — the seat's `harness = "herdr"` binding resolved through
  the `Harness` trait and launched via `tob harness run` semantics
  (`AgentCommandHarness.launchThroughHarnessRun`); no raw `hc run` on the
  conductor path.
- **Seat:** `bench-herdr` (throwaway bench seat; `tob-live-smoke` template,
  `runtime = pi`, `model = omlx/Qwen4-35B-A3B-oQ6e-mtp`). Leif's real seats file
  was not touched — the run used `TOB_SEATS=/tmp/tob-bench/tob.toml`.
- **Task (identical on the rune leg):**
  `verdict probe: is this seat harness backend reachable? answer in one short line.`
- **Command (the conductor send leg):**
  `tob agent bench-herdr send "<task>" --timeout 150`

## Outcome

- **done, exit 0** (`t1qy done`). The turn settled through the herdr backend.
- Bench terminal `tob-bench-herdr` (address `t1qy`) is a live Herdr terminal —
  the kind `tob agent status`'s `AgentSampler` samples (`hc ls` + one `hc read`
  per terminal, status line parsed by `AgentSampleParser.tokPerSecond`).

## tok/s — PartyDps sampler path (AgentSample → partyDps → PartyStatusReport)

| measure | value | source |
|---|---|---|
| per-seat tok/s (live) | **~34–39 tok/s** | the bench terminal's own status line during the turn's short generation window (`~39` on run 1, `~34` on run 3) — the sampler's primary source |
| model throughput | **~81–82 tok/s** | oMLX `generation_tps` for Qwen4-35B-A3B (the sampler's `fillUnknownTps` source); captured 81.77 before → 81.91 after |
| combined party tok/s | **= per-seat** | this bench run is a single seat; `partyDps` sums the working seats, so a one-seat party's combined rate equals its seat's rate |

## PartyStatusReport (dps)

The report shape `tob agent status` renders, filled with this run's measured
per-seat tok/s (the live status-line rate). Nil optionals are omitted by the
encoder, keys sorted:

```json
{
  "dps": {
    "combinedGenerationTps": 39.0,
    "perCharacter": {
      "bench-herdr": {
        "name": "bench-herdr",
        "samples": 1,
        "sessionAverageTps": 39.0
      }
    },
    "seats": [
      {
        "model": "omlx/Qwen4-35B-A3B-oQ6e-mtp",
        "name": "bench-herdr",
        "terminal": "t1qy",
        "tokPerSecond": 39.0
      }
    ]
  }
}
```

## Method and limits (honest)

- **The live tok/s is a short-window sample under contention.** The
  `tob-live-smoke` template answers in one short line, so the generation window
  is ~1–2 s; the status line was polled at high frequency and caught `~39`/`~34`
  tok/s. A concurrent live seat (`w-party-qwen`, Leif's own agent) was
  generating on the same Qwen4 model throughout, sharing the GPU — so the
  observed rate (~34–39) is roughly half the model's solo throughput (~81).
- **The oMLX usage delta cannot isolate the bench request.** Around the run,
  Qwen4 `completion_tokens` moved +3249 with +2 requests; the bench probe is one
  short-line request, so the delta is dominated by `w-party-qwen`. The per-run
  rate is therefore taken from the bench terminal's own status line, not the
  machine-wide delta.
- The bench seat never modified anything (the `tob-live-smoke` template is
  probe-only); the terminal was left live and is stopped by the bench teardown.
