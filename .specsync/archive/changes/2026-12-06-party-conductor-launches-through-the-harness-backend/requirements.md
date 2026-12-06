# Requirements notes

Existing requirements this change touches:

- REQ-core-42 (rune harness backend) — the backend exists; this change adds
  the conductor's party-level use of it under daemon ownership.
- REQ-core-45 (advisors' council memory) — untouched; noted because the party
  round shares the conductor path.
- The party launch path (party-cast-1 build step 4/5 in Agent.swift) — moves
  from `hc run` conventions / process-local rune to `tob harness run` with the
  seat's `harness` binding as the backend.

New requirement drafted in the delta: the conductor's party launch SHALL go
through `tob harness run` (the seat's `harness` binding is the backend), one
command SHALL switch the whole party between herdr and rune and print which is
live, rune sessions SHALL be owned by the tob daemon (surviving the requesting
tob process), and one identical task SHALL be run on each backend with party
tok/s recorded from the same sampler `tob agent status` uses.
