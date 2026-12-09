# Research

- Code read at 4a67c8c9: `Agent.swift` party/quest/send legs resolve
  `HerdrHarness` unconditionally for herdr seats and a process-local
  RuneHarness for rune legs (owning-process teardown — the process-exit loss
  Leif named). `DaemonRunner<H>` exists and drives seats through the harness
  trait, but nothing party-level routes through it yet.
- `HarnessSessionStore` already persists outcomes per session id under
  `~/.local/share/tob/sessions/` (TOB_SESSIONS override) — the record layer
  daemon-owned rune sessions need; the living-session ownership is the new
  work.
- `PartyDps` samples tok/s from the live status line plus per-model oMLX fill
  — the same sampler `tob agent status` renders; the bench reuses it.
- No prior change in `.specsync/archive` touches the conductor launch path.
