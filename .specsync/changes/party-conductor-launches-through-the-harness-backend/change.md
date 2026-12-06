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

- The conductor's party launch starts every seat through tob harness run semantics: the seat's harness binding (herdr or rune) is the backend that launches it; no hc run call remains in the conductor's launch path (Sources/tob/Commands/Agent.swift party/quest/send legs route through the Harness trait backends).
- One command switches the whole party between herdr and rune and prints which backend is live, by name, after the switch; a mixed-party request is refused with a plain message naming the seats and their conflicting bindings.
- Rune sessions the conductor starts are owned by the tob daemon: the daemon holds the RuneHarness and its HarnessSessionStore, so a rune session started for a party launch survives the tob process that requested it, and a later tob process can read (bounded transcript) and stop (kill) that session through the store.
- One identical task is run on each backend (herdr, then rune) and the party report records per-seat tok/s and combined party tok/s from the same sampler tob agent status uses (PartyDps AgentSample/PartyStatusReport path), one report per backend.
- No menu bar work, no repository visibility change, and no edits to the stranger-accuracy or deepseek-seat-swap branches are part of this change; the full swift test suite stays green.