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
