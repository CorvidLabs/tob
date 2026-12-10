# Plan

## Approach

A new `AgentsLive` model in TobKit (sources, cap, refusal text, report),
a public `SeatsConfig.agentsMaxLive` reader over the existing table parser,
an `AgentsCommand` on the registered surface, and a pre-claim cap check in
`HarnessRun.run`. The daemon-rune source reuses the seam's existing `status`
op (REQ-core-54); the herdr source reuses `HerdrHarness.ls()`. No daemon
changes; the queue/drain stay out.

## Out of scope

- FR-3 (`tob queue`) and FR-4 (daemon drain) — slice 2.
- Replacing `tob agent status` (the character view stays).
- Per-source scheduling policy.

## Steps

1. `AgentsLive` model: sources, count, headroom, cap parse, refusal text.
2. `SeatsError.invalidAgentsCap` + `SeatsConfig.agentsMaxLive`.
3. `gather(daemonSocket:hcPath:environment:)` with independent degradation.
4. `AgentsCommand` + surface registration.
5. `HarnessRun` cap refusal before the writer-guard claim.
6. Pins: cap parse (set/absent/garbage), refusal wording, headroom, report
   degradation, missing-socket/missing-hc real-path gather, surface pin,
   real-config-shape reader pin.

## Risks

- The cap counts a best-effort snapshot; a race can oversubscribe by one.
  Accepted (the FRD's consequential assumptions say the same).

## Constraints Consulted

- TOB-6 (plain failures), TOB-8 (one command per job), TOB-9 (real-path
  tests: missing socket + missing hc binary + real tob.toml shapes).
- REQ-core-44: the surface pin — the #119 lesson that green tests cannot
  see an unregistered command.

## Verification

- Full suite green; lint clean; live `tob agents` on this Mac (61 herdr
  terminals listed, daemon-rune source answered, cap line renders).
