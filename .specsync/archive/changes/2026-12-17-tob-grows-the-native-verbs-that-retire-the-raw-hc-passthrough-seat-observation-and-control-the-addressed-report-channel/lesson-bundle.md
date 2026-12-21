# Lesson bundle: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob grows the native verbs that retire the raw hc passthrough: seat observation and control, the addressed report channel, the task family with a session-scoped checkout writer hold, and the XP hooks for them
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/AgentsLive.swift, Sources/TobKit/GitWriterGuard.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HerdrHarness.swift, Sources/tob/Commands/Agent.swift, Sources/tob/Commands/AgentSession.swift, Sources/tob/Commands/AgentsCommand.swift, Sources/tob/Commands/Task.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentUnknownSeatTests.swift, Tests/TobKitTests/NativeVerbsTests.swift, changelog.d/2026-12-16-q-14-2-native-verbs.md, specs/core/core.spec.md, .chough/cases/core.native-verbs.cases.toml
- **Acceptance**: Every new verb works through the real command handler against the fake hc: correct exit codes (0/1/2/3/9/124), honest refusal lines, and no side effect on a refusal (an addressed send never spawns, rm never removes a live terminal). Two concurrent 'tob task run --bg' into one checkout: the second refuses while the first session is live; a settled hold is pruned by the next run. An idle session's session-level wait answers at once with .done on both surfaces. hc not_found refuses plainly, never as a raw JSON blob. 'agents --json' never prints an empty object on an encode failure. XP: task run/stop/rm, agent interrupt/rm and harness run pay; reads and waits never pay. Full suite green (895 tests, 0 failures at the recorded run) and fledge lint clean.

## Evidence

- Verification commit: `0cfb0ef7ac99bfeb18e39a95a9ed5da9a4404eeb`
- Base commit: `5202e95f89e212b6b86bc93b0df5c1e6f765a4d3`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Leif, 2026-12-11: "tob should be a way for me or an orchestrator to talk to
agents on our machines and I'd like it to use the herdr core. So I think
tob should basically have a set of verbs and functionality to do those
things." TOB-15 (hi/tob.md) is the pinned criterion: tob talks to agents
through its own verbs — the raw herdr passthrough removed entirely, never a
fallback.

The 2026-12-16 inventory (/tmp/q14-inventory/INVENTORY.md, q-14-1) found tob
is 74% herdr already (AgentCommandHarness, 2615 lines, the full hc arg shape;
RuneHarness; 23 `hc`-shelled sites) but had no verbs for the conductor's
every-cycle work: seat read/wait/interrupt/rm (one-off runs), `task` (the
cargo/test/CI one-offs — the largest missing piece), the addressed report
channel (an agent's only reply leg today is `tob harness run`, which risks
duplicating the seat's session), `agents --json`, and the XP hooks. The
inventory sized steps 1-4 at ~5-6h; Leif decided the shape 2026-12-16:
`hc attach` stays human-only, trust dialogs/keys stay on `hc`, harness-run
pays XP, the family name is `task`, put/label/events/keep deferred.

Constraints already in the code that this change must honor: REQ-core-56
(one writer per checkout, the GitWriterGuard), REQ-core-62 (the `[agents]
max_live` cap, fail closed), REQ-core-41 + TOB-10 (XP pays for writes, never
reads, no daily cap), TOB-6 (plain refusals, not stack traces).

Prior attempt: commit 5202e95 (branch feat/tob-native-verbs) implemented
steps 1-3 + 4 as one diff. The 2026-12-16 review (REVIEW-q142.md, kept with
the session record) found 8 findings; this change carries the fixes as part
of the same declared scope, before any approval: F1 the background task's
writer hold was released at spawn (the doc's parity claim was false) — the
hold is now session-scoped; F2 these records (this change + delta + cases);
F3 `task rm` pays; F4 the idle session-level settle maps to `.done`; F5 hc
`not_found` refuses plainly; F6 trailing newlines; F7 `agents --json` encode
failure refuses instead of printing `{}`; F8 the named test gaps. Dropping
the guard's parity claim instead of holding the record was considered and
rejected.

Ruled out: removing `struct Hc` (inventory step 6, a declared follow-up);
`harness run` consulting task session holds (known limit, stated in the
delta); a rune live count (RuneSession carries no pid/boot — cap fails
closed whenever a cap is set).

## From the change's design.md

# Design

No visual surface: this change is CLI verbs and a library seam (the Harness
trait, the GitWriterGuard hold records). There is nothing to prototype or
render; the design lives in the requirement deltas (deltas/core.md) and the
plan (plan.md). The one structural decision worth recording: the writer hold
for a backgrounded task is a session record (name/address, boot id, recorded
time) beside the pid records in the guard's rendezvous directory, written
before the pid record is removed, so there is never a window where the
checkout is held by nothing.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
