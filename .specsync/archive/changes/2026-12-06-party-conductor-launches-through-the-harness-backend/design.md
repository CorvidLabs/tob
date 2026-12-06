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
