# Lesson bundle: control-plane-slice-1-live-agents-and-cap

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Control-plane-slice-1-live-agents-and-cap
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/AgentsLive.swift, Sources/TobKit/SeatsConfig.swift, Sources/tob/Commands/AgentsCommand.swift, Sources/tob/Commands/Harness.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentsLiveTests.swift
- **Acceptance**: tob agents lists live agents from daemon rune sessions (status op) and herdr terminals (hc ls), each source degrading independently and honestly; the [agents] max_live cap is read from the tob config (unset = no cap, garbage refused); the report names the cap and headroom; tob harness run refuses at the cap with a plain message naming cap, count and holders; the agents command is pinned on the registered surface

## Evidence

- Verification commit: `e0f1c0700a6ce61014a05540fd2647608a744e37`
- Base commit: `033b6416bbe9788a8aa9e26746ae090d6a5e572e`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Leif chose the control plane as tob's next chapter (2026-12-10 interview),
in slices. The FRD was drafted 2026-12-09 with no open questions. TOB-12 is
the live-agents criterion; the cap's enforcement seam is `tob harness run`,
through which every spawn path already runs. This slice deliberately
excludes the queue (FR-3) and the daemon drain (FR-4) — slice 2.

## From the change's design.md

# Design

## Shapes

- `AgentsLiveSource { available, reason?, agents[] }`,
  `AgentsLiveAgent { name, state, source }`,
  `AgentsLive { rune, herdr, count, headroom(cap:), report(cap:) }`.
- `AgentsLive.maxLive(tables:) throws -> Int?` — the cap decision is pure and
  table-fed, so tests drive real config shapes without files.
- `SeatsConfig.agentsMaxLive(inHome:env:)` — the public config reader over
  the existing `parseTables`.
- `AgentsLive.gather(daemonSocket:hcPath:environment:)` — the real-path
  gather; each source's failure becomes that source's reason.
- `AgentsCommand` (CLI) and a pre-claim check in `HarnessRun.run` (FR-2).

## Invariants

- No cap set → `harness run` is never refused on concurrency (behavior
  unchanged for every existing user).
- A degraded source never removes the other source's rows, never throws out
  of `gather`, never hangs (bounded transport; the herdr side inherits hc's
  own timeouts).
- Refusals are plain (TOB-6): cap, count, holders, and the fix.

## Error Cases

- Unparseable `max_live` → `SeatsError.invalidAgentsCap` naming the raw value
  and the fix (remove the line for no cap).
- Daemon absent → "the tob daemon is not serving <path> (rune sessions are
  daemon-owned; start it with: tob daemon run)".

## Dependencies

- DaemonRuneTransport/daemon seam `status` op (REQ-core-54); HerdrHarness
  (`hc ls --json`); SeatsConfig's table parser; the ArgumentParser surface.

## From the change's testing.md

# Testing

- Full suite: 697 tests, 1 skipped, 0 failures; lint clean.
- Pins: cap parse (set/empty/absent/garbage), refusal wording (cap, count,
  holders), headroom incl. no-cap nil, per-source degradation in the report,
  real-path gather with a missing socket AND a missing hc binary,
  registered-surface pin, real tob.toml shape reader.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | AgentsLiveTests 7 tests (cap parse, refusal, headroom, report, gather degradation, surface pin, real-config reader) all pass; live run on this Mac lists 61 herdr terminals and names the cap line; full suite 697/1/0; lint clean. |

## Where these lessons go

- `specs/core/context.md`
