# Research

- The FRD (/tmp/tob-deferred-changes/FRD-control-plane.md) already scoped
  FR-1/FR-2 and resolved its open questions with Leif (2026-12-09). Leif
  re-confirmed slice order in the 2026-12-10 interview (agents + cap first,
  queue later).
- The daemon seam already serves a `status` op (REQ-core-54 work): the live
  view needs no daemon change.
- `HerdrHarness.ls()` already parses `hc ls --json`.
- The cap's enforcement seam is `tob harness run` — every conductor spawn
  path launches through it, so one check covers all launches.
- The #119 lesson (vault): pin the registered surface, not just the handler.
