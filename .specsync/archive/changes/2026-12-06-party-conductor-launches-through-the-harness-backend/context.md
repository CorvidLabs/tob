# Context

## Problem

Today the orchestra starts seats with `hc run` (herdr-core directly); `tob party
cast` only writes the pinned party file. `tob harness run` and `tob agent
<seat> send` exist and are unused by the conductor. Every seat is `harness =
herdr`, so the rune backend has no party-level path, and the rune sessions a
`tob agent party` round starts are process-local — they die when the tob
process that started them exits.

Leif's dispatch (2026-12-06): build the conductor launch through `tob harness
run`, one command switching the whole party between herdr and rune and
printing which is live, rune sessions owned by the tob daemon, one identical
task on each harness with party tok/s recorded from the same sampler `tob
agent status` uses.

## Grounding (code read, main 4a67c8c9)

- `Sources/tob/Commands/Agent.swift` — `agent party` resolves the backend from
  the seats' `harness` bindings, refuses mixed parties; the rune leg is
  process-local with owning-process teardown.
- `Sources/TobKit/Harness.swift` — the conductor-facing `Harness` trait
  (spawn/send/read/wait/ls/kill), generic over `SessionID`/`SpawnOptions`.
- `Sources/TobKit/HerdrHarness.swift` — herdr-core wrapper (`hc run --bg`,
  `hc read`, `hc wait`), the backend every seat uses today.
- `Sources/TobKit/RuneHarness.swift` — the rune backend facade (PTY children,
  named sessions, session store).
- `Sources/TobKit/Daemon.swift` — `DaemonRunner<H>` owns jobs and drives seats
  through the harness trait; the daemon is the resident owner rune sessions
  need.
- `Sources/TobKit/PartyDps.swift` — the tok/s sampler (`AgentSample` from the
  live status line, per-model oMLX fill) `tob agent status` renders.

## Open ends for scope

- The exact switch command surface (`tob party harness <party> herdr|rune`
  vs a flag on the conductor launch) is a build-stage decision.
- How rune sessions attach to the daemon's ownership (daemon holds the
  RuneHarness session store; requests via the daemon's existing seams).
