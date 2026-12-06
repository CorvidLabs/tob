# Testing notes

Planned evidence:

- Unit: the switch command resolves and prints the live backend; mixed-party
  refusals stay honest; the launch path names `tob harness run` semantics.
- Daemon ownership: a rune session started by the conductor is readable and
  stoppable by a later tob process (test where the machine allows; live check
  otherwise, recorded as evidence).
- Bench: one identical task per backend; party tok/s from the PartyDps sampler
  (the `agent status` sampler), recorded per backend.
- Full `swift test` suite green.
- `specsync check` exit 0.

## Recorded evidence (2026-12-06)

- **Unit / command path** — `Tests/TobKitTests/PartyHarnessTests.swift` (12
  tests: switch resolves + prints the live backend, mixed-party refusal names the
  seats and conflicting bindings, idempotent re-switch, the launch seam names
  `tob harness run` semantics, the daemon rune seam round-trips over a real Unix
  socket, the session-store record round-trips, daemon-absent fails honestly) and
  two command-path tests in `Tests/TobKitTests/TobCommandTests.swift`. Full suite:
  **566 executed, 0 failures, 1 skipped** (the pre-existing live-onboard test),
  `swift test` exit 0.
- **Daemon ownership** — `PartyHarnessTests` covers the seam round-trip (a session
  written by one `DaemonRuneTransport` is read by a second, a later process) and
  daemon-absent honesty; the live smoke confirmed daemon-up → honest read/stop and
  daemon-killed → plain daemon-absent failure in ~28 ms, no hang. The daemon-owned
  rune session is the party/council-round leg; the single-seat `agent send` rune
  leg is process-local and reaped by the conductor's owning-process teardown.
- **Bench** — one identical task per backend, party tok/s from the PartyDps
  sampler path (`AgentSample` → `partyDps` → `PartyStatusReport`):
  `evidence/bench-herdr.md` (herdr; live per-session ~34-39 tok/s from the
  terminal status line) and `evidence/bench-rune.md` (rune; the conductor exec'd
  the agent runtime — a `pi` child of the send process — turn settled `done`;
  per-seat = model throughput ~82 tok/s, the sampler's `fillUnknownTps` source,
  since a PTY rune session exposes no Herdr status line). Both legs ran through
  the conductor (`tob agent <seat> send`), no raw `hc run`.
- **Live machine note** — a concurrent live seat (`w-party-qwen`, Leif's own
  agent) was generating on the same Qwen4 model throughout, so the machine-wide
  oMLX usage delta cannot isolate a one-line probe; the reports cite the model's
  `generation_tps` and the herdr live status line, not the raw delta.
- **Reviewer** — the diff still needs `qwen38-reviewer` (tasks.md line 10); a
  worker does not start reviewers, so that step and `chough change ship` remain
  with the orchestrator/Leif.

## Requirement evidence

| Requirement | Evidence | Outcome |
|---|---|---|
| REQ-core-52 | Tests/TobKitTests/PartyHarnessTests.swift: switch resolution + live-backend print, honest mixed-party refusal, launchThroughHarnessRun seam (no hc run on the conductor path), PartyDps sampler recording; bench evidence/evidence/bench-herdr.md + bench-rune.md (identical task per backend, per-seat + combined tok/s); swift test 566 executed / 0 failures / 1 skipped | pass |
| REQ-daemon-1 | DaemonRune.swift seam: Unix-socket round-trip + store record round-trip + daemon-absent fast plain failure (PartyHarnessTests); daemon holds the RuneHarness so conductor-started rune sessions survive the requesting process; fledge run lint clean after the DaemonRune split | pass |
