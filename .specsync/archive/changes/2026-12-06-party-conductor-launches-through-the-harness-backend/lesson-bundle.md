# Lesson bundle: party-conductor-launches-through-the-harness-backend

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-conductor-launches-through-the-harness-backend
- **Kind**: Feature
- **Specs**: core, daemon
- **Paths**: Sources/tob/Commands/Agent.swift, Sources/tob/Commands/Harness.swift, Sources/tob/Commands/Daemon.swift, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/Party.swift, Sources/TobKit/PartyDps.swift, Sources/TobKit/RuneHarness.swift, Sources/TobKit/HarnessSessionStore.swift, Sources/TobKit/Daemon.swift, specs/core/requirements.md, specs/core/context.md, specs/core/tasks.md, Tests/TobKitTests/, Sources/TobKit/DaemonRune.swift, specs/daemon/requirements.md, specs/daemon/context.md, specs/daemon/tasks.md
- **Acceptance**: The conductor's party launch starts every seat through tob harness run semantics: the seat's harness binding (herdr or rune) is the backend that launches it; no hc run call remains in the conductor's launch path (Sources/tob/Commands/Agent.swift party/quest/send legs route through the Harness trait backends).
- **Acceptance**: One command switches the whole party between herdr and rune and prints which backend is live, by name, after the switch; a mixed-party request is refused with a plain message naming the seats and their conflicting bindings.
- **Acceptance**: Rune sessions the conductor starts are owned by the tob daemon: the daemon holds the RuneHarness and its HarnessSessionStore, so a rune session started for a party launch survives the tob process that requested it, and a later tob process can read (bounded transcript) and stop (kill) that session through the store.
- **Acceptance**: One identical task is run on each backend (herdr, then rune) and the party report records per-seat tok/s and combined party tok/s from the same sampler tob agent status uses (PartyDps AgentSample/PartyStatusReport path), one report per backend.
- **Acceptance**: No menu bar work, no repository visibility change, and no edits to the stranger-accuracy or deepseek-seat-swap branches are part of this change; the full swift test suite stays green.

## Evidence

- Verification commit: `98cb4bf611bce7fa1559b36b2bd7f808d3b49aa4`
- Base commit: `4a67c8c90f0566c639a02eab0cbe05334c098d87`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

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

## From the change's design.md

# Design

## Shape

- The conductor's party/quest/send legs stop calling `hc run` directly; they
  resolve each seat's backend from the seat's `harness` binding through the
  `Harness` trait (herdr via HerdrHarness — which keeps its own `hc`
  implementation — or rune via RuneHarness).
- One command (`tob party harness <party> herdr|rune` surface decided at
  build; the switch must work for the whole party) flips the party's backend
  and prints which backend is live, by name; mixed bindings refuse with the
  seat names and their conflicting bindings.
- The tob daemon process owns the live rune session: the daemon holds the
  RuneHarness and the PTY children. A later tob command reads or stops a rune
  session by asking the daemon (the daemon's resident seam), not by touching
  the PTY directly. The HarnessSessionStore file is the record of outcomes,
  not the living session.
- The bench runs one identical task per backend and records per-seat and
  combined party tok/s through the PartyDps sampler (`AgentSample` /
  `PartyStatusReport`), one report per backend.

## Bindings from Leif's scope approval (2026-12-06)

- The conductor does not call `hc run`. The herdr backend still may; `hc` is
  not removed from HerdrHarness.
- Daemon owns the live rune session; the session-store file is the record.
- Only new test file: `Tests/TobKitTests/PartyHarnessTests.swift`.
- No menu bar, no visibility change, no edits to PR #100 or #99 branches.

## From the change's testing.md

# Testing notes

Planned evidence:

- Unit: the switch command resolves and prints the live backend; mixed-party
  refusals stay honest; the launch path names `tob harness run` semantics.
- Daemon ownership: a rune session started by the conductor is readable and
  stoppable by a later tob process (test where the machine allows; live check
  otherwise, recorded as evidence).
- Bench: one identical task per backend; party tok/s from the PartyDps sampler
  (the `agent status` sampler), recorded per backend.
- Full `swift test` suite green.
- `specsync check` exit 0.

## Recorded evidence (2026-12-06)

- **Unit / command path** — `Tests/TobKitTests/PartyHarnessTests.swift` (12
  tests: switch resolves + prints the live backend, mixed-party refusal names the
  seats and conflicting bindings, idempotent re-switch, the launch seam names
  `tob harness run` semantics, the daemon rune seam round-trips over a real Unix
  socket, the session-store record round-trips, daemon-absent fails honestly) and
  two command-path tests in `Tests/TobKitTests/TobCommandTests.swift`. Full suite:
  **566 executed, 0 failures, 1 skipped** (the pre-existing live-onboard test),
  `swift test` exit 0.
- **Daemon ownership** — `PartyHarnessTests` covers the seam round-trip (a session
  written by one `DaemonRuneTransport` is read by a second, a later process) and
  daemon-absent honesty; the live smoke confirmed daemon-up → honest read/stop and
  daemon-killed → plain daemon-absent failure in ~28 ms, no hang. The daemon-owned
  rune session is the party/council-round leg; the single-seat `agent send` rune
  leg is process-local and reaped by the conductor's owning-process teardown.
- **Bench** — one identical task per backend, party tok/s from the PartyDps
  sampler path (`AgentSample` → `partyDps` → `PartyStatusReport`):
  `evidence/bench-herdr.md` (herdr; live per-session ~34-39 tok/s from the
  terminal status line) and `evidence/bench-rune.md` (rune; the conductor exec'd
  the agent runtime — a `pi` child of the send process — turn settled `done`;
  per-seat = model throughput ~82 tok/s, the sampler's `fillUnknownTps` source,
  since a PTY rune session exposes no Herdr status line). Both legs ran through
  the conductor (`tob agent <seat> send`), no raw `hc run`.
- **Live machine note** — a concurrent live seat (`w-party-qwen`, Leif's own
  agent) was generating on the same Qwen4 model throughout, so the machine-wide
  oMLX usage delta cannot isolate a one-line probe; the reports cite the model's
  `generation_tps` and the herdr live status line, not the raw delta.
- **Reviewer** — the diff still needs `qwen38-reviewer` (tasks.md line 10); a
  worker does not start reviewers, so that step and `chough change ship` remain
  with the orchestrator/Leif.

## Requirement evidence

| Requirement | Evidence | Outcome |
|---|---|---|
| REQ-core-52 | Tests/TobKitTests/PartyHarnessTests.swift: switch resolution + live-backend print, honest mixed-party refusal, launchThroughHarnessRun seam (no hc run on the conductor path), PartyDps sampler recording; bench evidence/evidence/bench-herdr.md + bench-rune.md (identical task per backend, per-seat + combined tok/s); swift test 566 executed / 0 failures / 1 skipped | pass |
| REQ-daemon-1 | DaemonRune.swift seam: Unix-socket round-trip + store record round-trip + daemon-absent fast plain failure (PartyHarnessTests); daemon holds the RuneHarness so conductor-started rune sessions survive the requesting process; fledge run lint clean after the DaemonRune split | pass |

## Where these lessons go

- `specs/core/context.md`
- `specs/daemon/context.md`
