# Plan

## Approach

The conductor's party/quest/send legs resolve each seat's backend from the
seat's `harness` binding through the `Harness` trait: herdr via HerdrHarness
(which keeps its own `hc`), rune via RuneHarness. No `hc run` call remains in
the conductor's path. One command switches the whole party between the
backends and prints which is live, by name; mixed bindings refuse, naming the
seats and their conflicting bindings. The tob daemon process owns the live
rune session (it holds the RuneHarness and the PTY children); a later tob
command reads or stops a rune session by asking the daemon, and the
HarnessSessionStore file remains the outcome record, not the living session.
The bench runs one identical task per backend and records per-seat and
combined party tok/s through the PartyDps sampler, one report per backend.
Only new test file: `Tests/TobKitTests/PartyHarnessTests.swift`.

## Out of scope

- Menu bar work.
- Repository visibility changes.
- Any edit on the stranger-accuracy (PR #100) or deepseek-seat-swap (PR #99)
  branches.
- Removing `hc` from HerdrHarness.

## Steps

1. Delta first: specs/core requirements delta drafted (new requirement for the
   conductor launch path; Modified REQ-core-42 if daemon-ownership wording
   needs it), companion scaffolds filled.
2. Backend resolution: party-level switch in
   `Sources/TobKit/AgentCommandHarness.swift` + `Sources/tob/Commands/`
   (Agent/Harness/Daemon command surfaces).
3. Daemon ownership: `DaemonRunner<H>` / `Sources/TobKit/Daemon.swift` holds
   the RuneHarness; the ask-the-daemon read/stop seam; RuneHarness and
   HarnessSessionStore wiring.
4. Conductor legs: `Agent.swift` party/quest/send route through the trait
   backends; mixed-party refusal.
5. Bench: one identical task per backend; tok/s via PartyDps sampler; one
   report per backend.
6. Tests: `Tests/TobKitTests/PartyHarnessTests.swift` (switch resolution,
   mixed refusal, daemon-ownership store round-trip, bench recording); full
   suite green.

## Risks

- The ask-the-daemon seam may need a new IPC surface on the daemon; keep it
  minimal (read/stop only) and honest when the daemon is absent.
- Mixed-party refusal must not regress today's single-backend parties.
- The rune leg is flaky on glitched turns; the bench records honest outcomes
  and retries once, marking the retry.

## Constraints consulted

- Leif's scope approval (2026-12-06, this chat): conductor never calls `hc
  run`; HerdrHarness keeps `hc`; daemon owns the live rune session; the
  session-store file is the record; only new test file
  `Tests/TobKitTests/PartyHarnessTests.swift`; core in affected_specs; no
  menu bar, no visibility change, no edits to PR #100 or #99.
- REQ-core-42 (rune backend parity), REQ-core-40 (live suite), the `Harness`
  trait design (`docs/DESIGN-harness-layer.md`).
