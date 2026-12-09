---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: testing
---

# Testing

Planned verification:
- Fake-runtime rune-launch test asserting the template body is delivered as the
  first message, task second (T1).
- Daemon lifecycle tests with a fake runtime: spawn, caller exit, status still
  live, stop (T2).
- Daemon auto-start idempotence: start-twice no-op exit 0 (T3).
- Unified status aggregation tests with fake backends, missing-rate marker (T4).
- Full `swift test` suite green at the change tip; real tob.toml md5 unchanged.

## Requirement evidence

| Requirement | Evidence | Outcome |
|---|---|---|
| REQ-core-54 | Worker commit `1e06b34d` on `party-harness-driving` (15 files, +1044/−106). T1: `TemplateBodyLoader.swift` (installed home first, `herdr-templates/` mirror fallback) + `RuneHarness` body-then-task delivery, pinned by `RuneHarnessTests.testRealPtyTemplateLaunchDeliversBodyThenTask`. T2: `DaemonRuneClient.swift` spawn/read/kill/status over the daemon-rune socket, daemon holds the `RuneSession` (`DaemonRune.swift` `DaemonRuneStatusWire`/`statuses`), pinned by `PartyHarnessTests.testDaemonOwnsTheRuneSessionAcrossTheCallerExit`. T3: `DaemonHandle.swift` idempotent ensure-running, pinned by `DaemonTests.testDaemonHandleStartsAndTwoConcurrentEnsuresStartOneDaemon` and `testDaemonHandleEnsureRunningReturnsFalseWhenTheDaemonRefusesAndStopsAtTheBound`. T4: `partySeats(herdr:rune:)` merge + `renderPartyTable` with dash markers, pinned by `PartyDpsTests.testPartySeatsMergeHerdrAndRuneWithSessionOwnedRates`, `testPartySeatsRuneRateIsBoundedByTheSpawnTime`, `testRenderPartyTableShowsRatesAndDashesForMissing`. Independent re-verification by the orchestrator at the merge tip: `swift build` exit 0, full `swift test` 586 tests / 0 failures / 1 skipped (honest env-dependent skip), `tools/lint_limits.py` clean. Real `~/.config/tob/tob.toml` md5 unchanged (e2ae4b3e2db5f0f852e3b78be945b294). T5: new files added to `specs/core/core.spec.md` files list; `docs/DEVELOPERS.md` project layout + test count updated. Worker caveat: DaemonHandle/DaemonRuneClient were reconstructed after an unrelated checkout collision (the orchestrator's own ci-flip work in the same tree — process failure on the orchestrator side, noted honestly); they compile and pass the suite, and the orchestrator re-read the reconstructed files against the wire protocol and call sites (Daemon.swift ops spawn/read/kill/status all handled; `DaemonRuneProxy` call sites intact). | passed |
