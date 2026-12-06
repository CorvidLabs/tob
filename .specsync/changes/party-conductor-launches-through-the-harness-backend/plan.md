# Plan

## Affected paths (complete list for the worker)

Code:
- `Sources/tob/Commands/Agent.swift` — the conductor's party/quest/send legs:
  route launches through the Harness trait backends (tob harness run
  semantics); the switch command lives here or calls into TobKit.
- `Sources/tob/Commands/Harness.swift` — `tob harness run` gains whatever the
  party switch needs (backend resolution by seat binding, live-backend print).
- `Sources/tob/Commands/Daemon.swift` — the daemon command surface for owning
  the RuneHarness.
- `Sources/TobKit/AgentCommandHarness.swift` — backend resolution helpers
  (`makeHerdrHarness`, `makeRuneBackendHarness`, `councilBackendKind`) gain the
  party-level switch; the rune harness construction moves to daemon ownership.
- `Sources/TobKit/Party.swift` — party launch path changes (no raw hc run).
- `Sources/TobKit/PartyDps.swift` — no logic change expected; the bench run
  uses the existing sampler (touched only if the report needs a backend tag).
- `Sources/TobKit/RuneHarness.swift` — daemon-owned construction; session
  store wiring.
- `Sources/TobKit/HarnessSessionStore.swift` — cross-process read/stop path
  (survives the requesting process).
- `Sources/TobKit/Daemon.swift` — `DaemonRunner<H>` holds the RuneHarness for
  party launches.

Specs:
- `specs/core/requirements.md` — the delta (new requirement; Modified
  REQ-core-42 if daemon-ownership wording needs it).
- `specs/core/context.md`, `specs/core/tasks.md` — companion scaffolds.

Tests:
- `Tests/TobKitTests/` — switch command resolution, mixed refusal, daemon
  ownership (store round-trip), per-backend bench recording.

## Explicitly out of scope

- Menu bar work.
- Repository visibility.
- Any edit on stranger-accuracy (PR #100) or deepseek-seat-swap (PR #99).
