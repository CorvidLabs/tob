---
id: party-conductor-launches-through-the-harness-backend
state: draft
type: feature
base_commit: 4a67c8c90f0566c639a02eab0cbe05334c098d87
---

# Party-conductor-launches-through-the-harness-backend

## Intent

The party conductor launches seats through `tob harness run`, so the seat's
`harness` binding is the launch backend instead of `hc run` conventions or a
written party file alone. One command switches the whole party between herdr
and rune and prints which backend is live. Rune sessions are owned by the tob
daemon, so they survive the tob process that asked for them. One identical
task is run on each backend and party tok/s is recorded from the same sampler
`tob agent status` uses (PartyDps).

## Affected Canonical Specs

- core

## Acceptance Criteria

- A party-level conductor launch goes through `tob harness run` (the seat's
  `harness` binding is the backend that starts the seat), not a raw `hc run`
  call in the conductor's path.
- One command switches the whole party between herdr and rune and prints
  which backend is live (named backend, per-seat binding honored).
- Rune sessions started by the conductor are owned by the tob daemon: they
  survive the tob process that requested the launch, and a later tob process
  can read and stop them.
- One identical task is run on each backend and the party report records
  tok/s from the same sampler `tob agent status` uses.
- The full test suite stays green; the live path is exercised with real
  sessions where the machine allows.
