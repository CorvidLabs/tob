---
id: 2026-12-21-morning-hygiene-sweep
title: "Morning hygiene sweep: lint limits, build warnings, test suite"
type: journal
tags: [chough/journal, tob/hygiene, tob/review]
date: 2026-12-21
time: 2026-12-21T15:13:38Z
kind: review
links: [2026-12-19-morning-hygiene-sweep]
actor:
  - terminal: worker (morning hygiene sweep, report-only)
---
# Morning hygiene sweep (2026-12-21)

Read-only sweep of the build and test baseline: `python3 tools/lint_limits.py`,
`swift build` (with a forced full recompile so every compiler warning is
surfaced), and `swift test`. No code changes, no commits, no pushes, no
gate/record commands.

## Chough / SpecSync state (checked first)

- `.chough/` exists → `chough next` was run before any edit.
- `chough next` reported **no active pointer** (exit 1): 6 open sessions
  (`2026-12-06-2026-12-06-rune-party-b`, `2026-12-09-2026-12-09-selfhosted-ci`,
  `2026-12-10-2026-12-10-agent-unknown-seat`, `2026-12-10-bootstrap-up-command`,
  `2026-12-12-2026-12-12-tob19-cli-selfupdate`,
  `2026-12-12-2026-12-12-tob20-morning-lessons`) but none active.
- This task is a **report-only sweep** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change, and it names no
  session/change. Following the repo's established convention for read-only
  audits (cf. `knowledge/journal/2026-12-19-morning-hygiene-sweep.md`): the
  journal note was written directly; no session was created; no `stage
  advance`/`skip`; no gate/record commands; no commits.

## Results

| Command | Exit | Outcome |
|---|---|---|
| `python3 tools/lint_limits.py` | 0 | `lint: clean — every file under 800 lines, every function at complexity 15 or under` |
| `swift build` (forced full recompile, all 84 `Sources`/`Packages` `.swift` files touched) | 0 | `swift build 2>&1 \| grep -c warning` → **88** raw lines (44 primary + 44 continuation; `GitWriterGuard.swift:22:14` emitted twice because TobKit compiles twice in the graph) |
| `swift test` | 0 | **`Executed 856 tests, with 1 test skipped and 0 failures (0 unexpected) in 157.513 (157.566) seconds`** — ~158s of test time (the `swift test` command itself took ~2m39s because the test targets were compiled for the first time after the build) |

### Build warning count

The raw `swift build 2>&1 \| grep -c warning` count is reported on a **forced
full recompile** (all 84 `.swift` files touched first) so every compiler
warning is surfaced. A warm-cache incremental `swift build` re-emits nothing
and would read 0, which is not comparable across days — this matches the
method used in the 12-15, 12-16 and 12-17 sweeps. Result: **88 raw lines =
43 unique `file:line:col`**, identical to the 12-19 baseline.

### `swift test` — completed

The suite ran to completion. The exact summary line (the `All tests` aggregate;
the per-target `TobKitTests.xctest` line reads `157.513 (157.565)` — identical
counts) is:

`Executed 856 tests, with 1 test skipped and 0 failures (0 unexpected) in 157.513 (157.566) seconds`

The single skip is the conditional live-onboard skip
(`OnboardLiveTests.testLiveOnboardFlowAgainstTheLiveServerIsGreenAndUnderBudget`,
skipped because the local hc seat is blocked on its permission dialog — an
honest environment skip that never fails CI). Same counts as the 12-19 baseline
(856 tests, 1 skipped, 0 failures). Test execution time (157.5s) is faster than
the 12-19 baseline (195.2s).

> Note: the first `swift test` attempt was stopped at the 10-minute limit before
> completing — it was still compiling the test targets (the first time they were
> built after the `swift build`), leaving only 120/856 tests recorded. A re-run
> with the test targets already compiled finished in ~2m39s total. This is a
> one-time compile cost, not a regression.

## Warnings — new vs yesterday

There is **no 12-20 morning hygiene sweep** in `knowledge/journal/` (the
previous sweep was 12-19), so the comparison baseline is the most recent
available sweep, **12-19**. The current set of 43 unique `file:line:col` is
byte-identical to the 12-19 baseline (verified by set-diff): **0 new, 0 fixed,
0 moved**. Note the source tree *did* change since 12-19 (commit
`8f198cf9 tob 0.6.0 dogfood: close q-21-1..q-21-5` and earlier commits touched
`Sources/Packages`), yet no new warnings were introduced and none were fixed.

## Full warning inventory (43 unique) — baseline for future runs

| file:line:col | warning |
|---|---|
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:383:57` | result of call to 'forward()' is unused |
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:514:13` | variable 'exitCode' was never mutated; consider changing to 'let' constant |
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:580:13` | variable 'exitCode' was never mutated; consider changing to 'let' constant |
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:583:13` | variable 'decoder' was never mutated; consider changing to 'let' constant |
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:602:29` | 'init(bytes:)' is deprecated: use `init(_:)` instead |
| `Packages/RuneCore/Sources/RuneCore/RunePTY.swift:753:14` | immutable value 'name' was never used; consider replacing with '_' or removing it |
| `Packages/RuneCore/Sources/RuneCore/RuneScreen.swift:303:9` | result of call to 'heal(row:)' is unused |
| `Packages/RuneCore/Sources/RuneCore/RuneScreen.swift:639:57` | left side of nil coalescing operator '??' has non-optional type 'Int', so the right side is never used |
| `Packages/RuneCore/Sources/RuneCore/RuneSession.swift:192:29` | 'init(bytes:)' is deprecated: use `init(_:)` instead |
| `Packages/RuneCore/Sources/RuneCore/RuneSession.swift:310:37` | 'init(bytes:)' is deprecated: use `init(_:)` instead |
| `Packages/RuneCore/Sources/RuneCore/RuneSession.swift:422:21` | 'init(bytes:)' is deprecated: use `init(_:)` instead |
| `Packages/RuneCore/Sources/RuneCore/RuneSessionPending.swift:394:13` | variable 'lineEnd' was never mutated; consider changing to 'let' constant |
| `Packages/RuneCore/Sources/RuneCore/RuneTables.swift:39:9` | will never be executed |
| `Sources/TobKit/AgentCommandHarness.swift:287:63` | immutable value 'fromPath' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/AgentCommandHarness.swift:557:13` | initialization of immutable value 'kit' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/TobKit/ComfyUIClient.swift:160:20` | no 'async' operations occur within 'await' expression |
| `Sources/TobKit/ComfyUIClient.swift:186:13` | variable 'payload' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/DaemonRune.swift:367:9` | using '_' to ignore the result of a Void-returning function is redundant |
| `Sources/TobKit/DaemonRune.swift:535:29` | immutable value 'peerGID' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/DaemonRune.swift:671:28` | result of call to 'sync(execute:)' is unused |
| `Sources/TobKit/DaemonRune.swift:765:13` | variable 'request' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/DaemonRuneClient.swift:24:49` | left side of nil coalescing operator '??' has non-optional type 'Bool', so the right side is never used |
| `Sources/TobKit/DaemonRuneClient.swift:62:13` | variable 'request' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/DaemonRunner.swift:112:13` | result of 'try?' is unused |
| `Sources/TobKit/EvidenceLedger.swift:769:56` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/GitWriterGuard.swift:22:14` | associated value 'held(_:checkout:)' of 'Sendable'-conforming enum 'GuardError' contains non-Sendable type 'GitWriterGuard.Holder' |
| `Sources/TobKit/Omlx.swift:384:13` | variable 'configuration' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/Party.swift:248:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/RawHTTP.swift:138:28` | immutable value 'first' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/RuneHarness.swift:175:21` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/RuneHarness.swift:253:46` | trailing closure in this context is confusable with the body of the statement; pass as a parenthesized argument to silence this warning |
| `Sources/TobKit/RuneHarness.swift:254:41` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/RuneHarness.swift:267:29` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/SeatsConfig.swift:134:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/SeatsConfig.swift:248:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/SeatsConfig.swift:285:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/SelfUpdate.swift:244:20` | immutable value 'response' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/Agent.swift:152:13` | initialization of immutable value 'kit' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/tob/Commands/Show.swift:92:13` | initialization of immutable value 'dir' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:129:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:193:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:96:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Onboard.swift:406:9` | initialization of immutable value 'sessionID' was never used; consider replacing with assignment to '_' or removing it |

All 43 are pre-existing style lints (unused values, never-mutated vars,
unnecessary effect markers, one deprecated API, one unreachable branch) — no
new *kinds* of warnings; the build remains error-free.

## Verdict

**build: pass** (exit 0, lint gate clean). **test: pass** — full suite
completed in ~158s: 856 tests, 0 failures, 1 skipped. Warnings: **43 unique**
— unchanged from the 12-19 baseline (no new, no fixed, no moved). No new
warning *types*.
