---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: testing
---

# Testing

Method: every verb test drives the real command handler
(`XCommand.command(...).parseAsRoot().run()`) against a fake `hc` on PATH
whose JSON shapes are live captures from the installed herdr (`/opt/homebrew/
bin/hc` 0.1.x shapes recorded in the fixture), plus a fake daemon served from
a short home for the rune leg. No mock-server harness, no RPC double.

Coverage:

- `Tests/TobKitTests/NativeVerbsTests.swift` — 40 tests: the five task verbs
  (exit codes, argv the trait receives, cap ordering, guard refuses, two
  concurrent `--bg` runs with the second refusing, foreground-timeout hold +
  settle-prune, idle settle → done, plain not_found refusals), the seat verbs
  (read/wait/interrupt/rm through AgentCommandHarness and the daemon leg,
  rune refusals naming the daemon surface, addressed send landing on the
  daemon-owned session, idle wait → done), `agents --json`/`--all` (both
  sources, marked finished terminals, the UTF-8 encode refusal), XP key
  symmetry (task run/stop/rm pay; reads and waits never pay).
- `Tests/TobKitTests/AgentUnknownSeatTests.swift` — unchanged behavior pins
  for unknown seats.
- Red checks (proving the tests fail without the fix): neutralizing the F4
  idle→done mapping failed
  `testAgentWaitOnAnIdleSessionAnswersDoneAtOnce` and
  `testTaskWaitOnAnIdleSessionIsDone` with exit 2/1 "unobserved"; the
  concurrent-bg test was written against the pre-fix behavior first and
  failed (the second run spawned) before the session hold existed.
- Whole suite: `swift test` — 895 tests, 1 skipped, 0 failures (~158 s).
- Lint: `fledge run lint` clean (800-line / complexity-15 ceilings). The
  repo has no `fmt` task.
- Old-input compatibility: the guard's session records are additive — a
  checkout held only by pid records behaves exactly as before, and a
  `session-*` record from a previous boot or dead session is skipped by
  `liveHolders` and backstop-pruned; the harness decode changes are
  additive fields with defaults.

Evidence: session log + this record; counts above are from the runs recorded
in the session checkpoint.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-62 | `swift test` NativeVerbsTests 40/0 at d5f64e8: `testAgentsJsonCarriesAddressesCapViewAndUnavailableReasons`, `testAgentsJsonWithBothSourcesAnswering` and `testAgentsAllAddsFinishedTerminalsWithoutCountingThem` pin the two-source view, the per-source reason lines, the sorted-key JSON with addresses/cap view, and `--all`'s marked finished terminals outside the cap; `testAgentsJsonEncodingFailureIsAPlainRefusalNotAnEmptyObject` pins the encode failure as a plain stderr refusal with exit 1 (REVIEW-q142 F7); cap behavior: `testTaskRunRefusesAtTheLiveAgentCap`, `testTaskRunSucceedsWithHeadroomUnderTheCap`, `testTaskRunFailsClosedWhenTheLiveCountIsUnknown`, `testTaskRunRefusesAtTheCapBeforeTheWriterGuard` (cap refusal precedes the guard claim; fail closed on unknown count). Full suite 895/0. |
| REQ-core-63 | `swift test` NativeVerbsTests 40/0 at d5f64e8: seat observation/control through the trait with no raw `hc` on the path (`testAgentReadPrintsTheSeatTerminalThroughTheBackend`, `testAgentReadLinesFlagRidesThroughToHc`, `testAgentInterruptPressesTheStopKeyAndReportsIt`, `testAgentInterruptThatDidNotStopIsExitOne`, `testAgentRmRefusesALiveSessionAndRemovesNothing`, `testAgentRmRemovesTheFinishedTerminal`); session-level idle settle → `.done` on both surfaces (`testAgentWaitOnAnIdleSessionAnswersDoneAtOnce`, `testTaskWaitOnAnIdleSessionIsDone` — red-checked: neutralizing the mapping fails both); honest 124 (`testAgentWaitUnsettledIsTheHonest124`, `testTaskWaitUnsettledIsTheHonest124`); addressed send never spawns (`testAgentSendAddressRoutesToTheNamedTerminal`, `testAgentSendAddressOnARuneSeatWithTheDaemonServingLandsTheReport`); rune refusals name the daemon surface (`testRuneSeatSessionControlRefusesNamingTheDaemonSurface`, `testAgentReadRuneSeatWithoutDaemonRefusesNamingTheSocket`, `testAgentSendAddressOnARuneSeatWithoutDaemonRefuses`); `not_found` is a plain one-line refusal (`testTaskVerbsMapHcNotFoundToAPlainRefusal`, `testAgentReadOnAVanishedTerminalRefusesPlainly` — REVIEW-q142 F5); XP symmetry (`testWorkItemKeysTheNewPayingVerbs`, `testWorkItemLeavesTheReadsUnpaid`, `testUsageKeysForTheNewVerbs`). Full suite 895/0. |
| REQ-core-64 | `swift test` NativeVerbsTests 40/0 at d5f64e8: the five task verbs through the handler (`testTaskRunBackgroundSpawnsAndPrintsTheNextSteps`, `testTaskRunForegroundWaitsAndPassesTheExitCodeThrough`, `testTaskObservationAndControlVerbsRouteThroughTheTrait`, `testTaskWaitUnsettledIsTheHonest124`); the writer guard's session-scoped hold (REVIEW-q142 F1): `testTaskRunRefusesAHeldCheckout`, `testTwoConcurrentBackgroundTaskRunsIntoOneCheckoutTheSecondRefuses` (the missing test the review demanded — written red against the pre-fix behavior), `testAForegroundTimeoutHoldsTheCheckoutAndTheNextRunPrunesItOnceTheSessionIsGone`; cap ordering and headroom (`testTaskRunRefusesAtTheCapBeforeTheWriterGuard`, `testTaskRunSucceedsWithHeadroomUnderTheCap`); `task rm` pays like `agent rm` (`testWorkItemKeysTheNewPayingVerbs` — REVIEW-q142 F3). Full suite 895/0. |
