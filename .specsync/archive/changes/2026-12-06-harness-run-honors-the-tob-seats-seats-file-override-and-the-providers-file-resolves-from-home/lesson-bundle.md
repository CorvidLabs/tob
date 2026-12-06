# Lesson bundle: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Harness run honors the TOB_SEATS seats-file override and the providers file resolves from home
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/TobKit/Seat.swift, Sources/TobKit/SeatsConfig.swift, Sources/tob/Commands/Harness.swift, Sources/tob/Onboard.swift, Tests/TobKitTests/HarnessRealPathTests.swift
- **Acceptance**: seats-file override resolves through the config home providers table; unknown providers refuse; onboard writes and never overwrites providers.toml

## Evidence

- Verification commit: `b4d7ab3139db1f7d8eada5611129aaec67cd494e`
- Base commit: `d82430a7bec8ab44023b8b7b3db270785cd837b6`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

`tob harness run <seat>` and `tob seat show <seat>` resolved against the default
config home and dropped the process environment, so the documented `TOB_SEATS`
seats-file override was ignored on the run path. `SeatsConfig.resolve` then
passed that same override into `providers(inHome:env:)`, which reads its
argument as the providers file: a `TOB_SEATS`-pointed roster became the
providers path, no `[providers.*]` table was found in it, and every seat
refused as unknown-provider.

How it was noticed: a rune-bound seat could not be run at all while answering
how the rune backend works, and the fresh-Mac roster check found the same
refusal on every seat of an override roster.

What is settled here:

- The providers file resolves from the config home (which follows
  `TOB_CONFIG_HOME`) like every other lookup. The interim `TOB_PROVIDERS` read
  from the branch's first commit is dropped: no test and no document ever
  referenced it.
- Only the seats-file override reaches a resolver. `TOB_HARNESS`, `TOB_SEAT`
  and every other variable still change nothing (REQ-core-25, TOB-5).
- `tob onboard` writes `provider` and `runtime` on every seat of the template,
  so a fresh roster is harness-run-capable without a hand edit.
- Rejected: keeping `TOB_PROVIDERS` as a second override. It shipped in the
  first commit of this branch, was never documented or tested, and it split
  one setting into two.

Not recorded, and why: `specsync change answer` refuses with "workflow-v2
baseline cutoff must be an ancestor of its introduction's first parent", so
the interview cannot be written into this change. The intended answers are the
acceptance criteria below, `public_contract` = yes (the run path's behaviour
and `SeatConfig.resolve`'s signature both change) and `architecture_risk` = no
(no architecture, persisted data or security boundary moves; the files span
`Sources/TobKit` and `Sources/tob` but the seats domain does not). The blocker
is recorded in the session checkpoint, not here.

## From the change's design.md

# Design

One resolver, one override, one providers source.

- `SeatConfig.resolve(name:inHome:env:)` takes the seats-file override and
  hands it to `SeatsConfig.resolve`. The caller that owns the process
  environment supplies it, so the library stays free of `ProcessInfo` and the
  two command paths (`harness run`, `seat show`) pass `TOB_SEATS` the same way
  `AgentCommandHarness` already does.
- `SeatsConfig.resolve` calls `providers(inHome:env: nil)`. `providers()` reads
  its `env` argument as the providers *file path*, so handing it the seats
  override is what made a `TOB_SEATS`-pointed roster refuse every seat as
  unknown-provider. The config home is the one place the providers file comes
  from, and it already follows `TOB_CONFIG_HOME`.
- Rejected: `TOB_PROVIDERS` as a second override. It appeared in the first
  commit of this branch, no test or document referenced it, and it split one
  setting into two without a caller.
- `tob onboard` writes `provider` and `runtime` on every seat of the template.
  A seat without them is an incomplete seat and refuses, so a fresh roster has
  to be runnable out of the box rather than after a hand edit.

No new type, no new file, no persisted format changes. The seats file format is
untouched; only which file a resolver reads changes.

## From the change's testing.md

# Testing

Everything below ran in a `seat-env-fix` worktree of the tob checkout at
commit d82430a, on 2026-12-05.

- `swift test` — **522 tests, 1 test skipped, 0 failures** in 96.2 s. The skip
  is `OnboardLiveTests.testLiveOnboardFlowAgainstTheLiveServerIsGreenAndUnderBudget`,
  which skips itself when the local `hc` seat is blocked on its permission
  dialog. Two earlier full runs on this branch, before the new test existed,
  were 521/1/0.
- `fledge run lint` — exit 0, clean: every file under 800 lines, every
  function at complexity 15 or under.
- `specsync check --spec core` — exit 0. 1 spec checked, 1 passed, 9 warnings,
  0 failed. File coverage 42/47 (89%), LOC coverage 13407/16227 (82%).
- New test `HarnessRealPathTests.testSeatResolveTakesTheSeatsFileOverrideNotTheProvidersPath`
  resolves a seat through a `TOB_SEATS`-pointed roster whose file holds no
  `[providers.*]` table, with the providers file only in the config home, then
  asserts an undeclared provider still refuses. On the pre-fix line
  (`providers(inHome: home, env: env)`) it fails with
  `unknown provider: omlx (no [providers/omlx] entry in the providers config)`;
  with the fix it passes. The old input still passes:
  `testSeatResolveIgnoresEnvironmentOverrides` is unchanged and green.

Not run, and not claimed:

- The live rune-backend drive (a rune-bound seat completing a task through
  oMLX, exit 0, honest refusals exit 1). That evidence belongs to the earlier
  worker's report; nothing in this session re-ran it, so it is not recorded
  here as verified.
- `specsync change check --commit`, and the interview. Both refuse with
  "workflow-v2 baseline cutoff must be an ancestor of its introduction's first
  parent": `.specsync/workflow-v2-baseline.json` names cutoff commit a52659e,
  which the 2026-12-05 history rewrite orphaned. `specsync doctor` reports the
  finding but its suggested fix (restore the record from Git, or remove the
  stray directory) does not apply.

## Where these lessons go

- `specs/core/context.md`
