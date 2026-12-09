# Bench report — rune backend

- **Change:** party-conductor-launches-through-the-harness-backend
- **Date:** 2026-12-06 (UTC)
- **Backend:** `rune` — the seat's `harness = "rune"` binding resolved through
  the `Harness` trait; the conductor's rune leg
  (`AgentCommandHarness.makeRuneBackendHarness` → `RuneHarness`) exec'd the
  seat's agent runtime directly on the rune PTY backend via `tob harness run`
  semantics. No raw `hc run` on the conductor path.
- **Seat:** `bench-rune` (throwaway bench seat; `tob-live-smoke` template,
  `runtime = pi`, `model = omlx/Qwen4-35B-A3B-oQ6e-mtp`). Leif's real seats file
  was not touched — the run used `TOB_SEATS=/tmp/tob-bench/tob.toml`.
- **Task (identical on the herdr leg):**
  `verdict probe: is this seat harness backend reachable? answer in one short line.`
- **Command (the conductor send leg):**
  `tob agent bench-rune send "<task>" --timeout 150`

## Outcome

- **done, exit 0** (`tob-bench-rune done`), consistently across five runs.
- The rune backend exec'd the agent runtime: a `pi` process was observed as a
  **child of the conductor send process** (pid 59327, ppid 59323 = the `tob
  agent bench-rune send` pid), alive ~1-2 s for the turn, then reaped when the
  owning process tore the session down. The launch is the seat's resolved
  runtime (`pi`); the probe was delivered as the session's first send and the
  turn settled `done`.
- **Daemon ownership note:** the single-seat `agent send` rune leg is
  process-local by design and the owning process reaps its session (the
  conductor's rune branch). The **daemon-owned** rune session — the one that
  survives the requesting process and is read/stopped by asking the daemon — is
  the party/council-round leg (`DaemonRuneProxy`, `tob council party`), which is
  exercised by `Tests/TobKitTests/PartyHarnessTests.swift` (seam round-trip over
  a real Unix socket, store record round-trip, daemon-absent honesty) and the
  live smoke (daemon up → honest read/stop; daemon killed → plain daemon-absent
  failure in ~28 ms, no hang).

## tok/s — PartyDps sampler path (AgentSample → partyDps → PartyStatusReport)

| measure | value | source |
|---|---|---|
| per-seat tok/s | **~82 tok/s** | oMLX `generation_tps` for Qwen4-35B-A3B — the sampler's `fillUnknownTps` model source (captured 82.12 before → 82.15 after the run) |
| combined party tok/s | **= per-seat** | this bench run is a single seat; `partyDps` sums the working seats, so a one-seat party's combined rate equals its seat's rate |

**Why the model source and not a live status line:** the rune session is a PTY
child of the conductor, **not a Herdr terminal**, so `tob agent status`'s
`AgentSampler` (`hc ls` + `hc read`) does not see it and there is no status line
to parse. The honest per-seat rate for the rune leg is therefore the model's
generation throughput — the same oMLX source `fillUnknownTps` uses for a working
seat whose status line yields no tok/s. (The herdr leg, by contrast, *does*
expose a live per-session status-line rate — see `bench-herdr.md`.)

## PartyStatusReport (dps)

The report shape `tob agent status` renders. The rune seat is not a Herdr
terminal, so this is the report the PartyDps path yields when the seat's
measured model throughput is fed through it as a working `AgentSample`
(`fillUnknownTps` assigns the model rate). Nil optionals omitted, keys sorted:

```json
{
  "dps": {
    "combinedGenerationTps": 82.0,
    "perCharacter": {
      "bench-rune": {
        "name": "bench-rune",
        "samples": 1,
        "sessionAverageTps": 82.0
      }
    },
    "seats": [
      {
        "model": "omlx/Qwen4-35B-A3B-oQ6e-mtp",
        "name": "bench-rune",
        "terminal": "rune:tob-bench-rune",
        "tokPerSecond": 82.0
      }
    ]
  }
}
```

## Method and limits (honest)

- **The oMLX usage delta cannot isolate the bench request.** Around the run,
  Qwen4 `completion_tokens` moved +7415 with +2 requests; the bench probe is one
  short-line request, so the delta is dominated by a concurrent live seat
  (`w-party-qwen`, Leif's own agent) generating on the same model. The per-seat
  rate is therefore the model's `generation_tps`, not the machine-wide delta.
- **The ~82 tok/s is the model's daily throughput, not a contended live sample.**
  The herdr leg's live status-line rate (~34-39 tok/s) was measured under GPU
  contention with `w-party-qwen`; the rune leg has no live status line, so its
  figure is the model's solo throughput. The two are **not** directly comparable
  — the same Qwen4 model runs on both backends, so its throughput (~81-82 tok/s)
  is the fair common measure; the herdr live sample additionally shows the
  contention effect.
- The bench seat never modified anything (the `tob-live-smoke` template is
  probe-only); the process-local rune session was reaped by the conductor's
  owning-process teardown.
