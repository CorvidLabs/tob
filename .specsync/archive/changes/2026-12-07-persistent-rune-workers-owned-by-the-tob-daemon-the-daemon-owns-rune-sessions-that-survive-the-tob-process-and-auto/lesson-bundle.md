# Lesson bundle: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Persistent rune workers owned by the tob daemon: the daemon owns rune sessions that survive the tob process and auto-starts on demand; rune launches deliver the seat template body as the agent first message (closing the gap the bench checker found: herdr prepends the body, rune execd only the runtime argv); tob agent status shows the unified party view with rune and herdr seats, name, backend, state and per-session tok/s from PiSessionUsageSampler. Herdr Core stays first-class; hc untouched.
- **Kind**: Feature
- **Specs**: core, daemon, dashboard, omlx, quest, vault, image
- **Paths**: Sources/TobKit, Packages/RuneCore, Sources/tob
- **Acceptance**: 1. A rune seat launched through the tob daemon keeps working after the launching tob process exits, and tob agent status lists it with its state. 2. The daemon auto-starts on demand: a tob command that needs the daemon starts it idempotently if it is not running (a second start is a no-op, not an error). 3. tob agent status shows one row per live seat across both backends with: name, backend (rune or herdr), state, and per-session tok/s from PiSessionUsageSampler; herdr rows come from hc, rune rows from the daemon-owned rune sessions. 4. A rune seat launched with a template delivers that template body as the agent's first message (the same behavior herdr's dispatch has); a unit or integration test pins it. 5. The real seats config is not modified by this change; hc behavior is unchanged. 6. Tests cover the daemon session lifecycle (spawn, status after caller exit, stop) and the unified status aggregation with fake backends.

## Evidence

- Verification commit: `3b60e83a94e891871541c469132a47cf544147ba`
- Base commit: `6a9a517945db44cd059c8bf8129b3c2800574c37`
- Verified by: `specsync check --spec core --spec daemon --spec dashboard --spec image --spec omlx --spec quest --spec vault`

## From the change's context.md

# Context

Piece 2 of the rune party flip (ticket B of six, agreed with Leif on
2026-12-06). The shipped bench change (REQ-core-53, archived) proved
session-owned rates are measurable for both backends (herdr 150.7 vs rune
147.6 tok/s, indicative only) and exposed two blockers the bench checker
verified in code: rune launches skip the seat template's body (herdr prepends
it; a rune seat runs without its persona), and rune sessions die with their
caller. Both must land before bench 2 (median of 3, identical delivered
prompts) and before any seat default flips.

Constraints from Leif's earlier decisions: Herdr Core stays first-class (hc
untouched); workers build code via rune-dispatched deepseek seats (dogfooding);
the daemon auto-starts on demand; no seat flip and no tob.toml edit in this
change; the party watch TUI is ticket C, separately scoped.

## From the change's design.md

# Design

1. Template body: a `TemplateBodyLoader` in TobKit resolves a template name to
   its body file — installed templates home first, repo mirror fallback, a
   plain error if neither has it. `RuneHarness` delivers body then task as the
   first two sends on agent-runtime launches; shell-command launches unchanged.
2. Persistence: `DaemonRuneSessions` gains spawn/status; the daemon process
   keeps each `RuneSession` alive per name; socket methods: spawn (name, task,
   template, cwd, options), status (all sessions: name, state, idle), read
   (transcript tail), stop (name). The client side in TobKit mirrors them.
   Daemon auto-start: `DaemonHandle.ensureRunning()` — probe the socket, spawn
   `tob daemon run` when absent, wait for the socket, re-probe; idempotent.
3. Unified status: the status command merges herdr rows (existing hc sampling)
   with daemon rune rows into PartySeat (name, backend, state, tokPerSec);
   the CLI prints the party table. Missing rate prints a dash, never a guess.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
- `specs/daemon/context.md`
- `specs/dashboard/context.md`
- `specs/omlx/context.md`
- `specs/quest/context.md`
- `specs/vault/context.md`
- `specs/image/context.md`
