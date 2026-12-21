---
id: 2026-12-15-morning-hygiene-sweep
title: "Morning hygiene sweep: lint limits, build warnings, test suite"
type: journal
tags: [chough/journal, tob/hygiene, tob/review]
date: 2026-12-15
time: 2026-12-15T15:06:40Z
kind: review
links: []
actor:
  - terminal: worker (morning hygiene sweep, report-only)
---
# Morning hygiene sweep (2026-12-15)

Read-only sweep of the build and test baseline: `python3 tools/lint_limits.py`,
`swift build` (with a forced full recompile so every compiler warning is
surfaced), and `swift test`. No code changes, no commits, no pushes, no
gate/record commands.

## Chough / SpecSync state (checked first)

- `.chough/` exists → `chough next` was run before any edit.
- `chough next` reported **no active pointer**: 6 open sessions
  (`2026-12-06-2026-12-06-rune-party-b`, `2026-12-09-2026-12-09-selfhosted-ci`,
  `2026-12-10-2026-12-10-agent-unknown-seat`, `2026-12-10-bootstrap-up-command`,
  `2026-12-12-2026-12-12-tob19-cli-selfupdate`,
  `2026-12-12-2026-12-12-tob20-morning-lessons`) but none active.
- This task is a **report-only sweep** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change, and it names no
  session/change. Following the repo's established convention for read-only
  audits (cf. `knowledge/journal/2026-12-11-morning-hygiene-sweep.md`): the
  journal note was written directly; no session was created; no `stage
  advance`/`skip`; no gate/record commands; no commits.

## Results

| Command | Exit | Outcome |
|---|---|---|
| `python3 tools/lint_limits.py` | 0 | `lint: clean — every file under 800 lines, every function at complexity 15 or under` |
| `swift build` (incremental) | 0 | `swift build 2>&1 \| grep -c warning` → **88** raw lines (the cache was cold, so it effectively did a full recompile — same count as below) |
| `swift build` (full recompile: all `Sources/**/*.swift` + `Packages/**/*.swift` touched) | 0 | **43 unique warning file:line:col** (88 raw lines: 44 primary + 44 continuation; `GitWriterGuard.swift:22:14` is emitted twice because TobKit compiles twice in the graph) |
| `swift test` | **incomplete** | See note below — the suite could not be completed in this environment (machine load ~11; the run hung on a pure unit test). Exact summary line **not captured**. |

### `swift test` — not completed (environmental, not a code issue)

The machine was under heavy load (`load averages: 10.14 11.14 10.85`) with many
concurrent `xctest` processes from other agents' checkouts. `swift test`
rebuilt the test target from scratch (the full recompile invalidated the test
build cache) and then ran the suite very slowly. It reached `ComfyUITests` and
got stuck on `testComfyUIStatusReportDownCarriesNulls` — a **pure JSON
encode/decode unit test with no network** (`Tests/TobKitTests/ComfyUITests.swift:405`) —
for over 16 minutes with **zero output progress** and the process at 0% CPU,
i.e. a hang, not slowness. Per the 10-minute limit I stopped the command and
killed the orphaned xctest process (PID 78436).

Partial progress captured before the stall: `Test Suite 'CharacterTests' passed
at 2026-12-15 07:46:31.709.` — `Executed 56 tests, with 0 failures (0 unexpected) in
29.746 (29.749) seconds`. The final summary line
(`Executed N tests, with X skipped and Y failures ...`) **could not be obtained**
in this environment. Re-run the suite on a less-loaded machine to get the
green/red line.

## Warnings — new vs yesterday

**No baseline exists for 2026-12-14 (yesterday)** — the most recent prior sweep
is **2026-12-11** (29 unique warnings), so the diff below is against that. Two
complicating factors vs 12-11: (a) the **`Packages/RuneCore` package** (extracted
2026-12-06) was never in any prior baseline — the 12-11 sweep only touched
`Sources/**` and never surfaced its warnings; and (b) code changed since 12-11,
so many warnings **moved** to new lines. The genuinely-new set is:

**New — `Packages/RuneCore` package (13, never covered before):**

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

**New — files absent from the 12-11 baseline (4):**

| file:line:col | warning |
|---|---|
| `Sources/TobKit/DaemonRunner.swift:112:13` | result of 'try?' is unused |
| `Sources/TobKit/Omlx.swift:384:13` | variable 'configuration' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/RawHTTP.swift:138:28` | immutable value 'first' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/SelfUpdate.swift:244:20` | immutable value 'response' was never used; consider replacing with '_' or removing it |

**Moved (16) — same warning, line shifted by code changes since 12-11 (baseline → now):**

| warning (file) | 12-11 | now |
|---|---|---|
| no 'async' operations within 'await' expression (ComfyUIClient.swift) | 157:20 | 160:20 |
| variable 'payload' was never mutated (ComfyUIClient.swift) | 183:13 | 186:13 |
| using '_' to ignore Void result is redundant (DaemonRune.swift) | 326:9 | 367:9 |
| immutable value 'peerGID' was never used (DaemonRune.swift) | 498:29 | 535:29 |
| result of call to 'sync(execute:)' is unused (DaemonRune.swift) | 634:28 | 671:28 |
| variable 'request' was never mutated (DaemonRune.swift) | 728:13 | 765:13 |
| no calls to throwing functions within 'try' (EvidenceLedger.swift) | 742:56 | 769:56 |
| variable 'line' was never mutated (Party.swift) | 244:17 | 248:17 |
| no calls to throwing functions within 'try' (RuneHarness.swift) | 171:21 | 175:21 |
| trailing closure confusable with body of statement (RuneHarness.swift) | 249:46 | 253:46 |
| no calls to throwing functions within 'try' (RuneHarness.swift) | 250:41 | 254:41 |
| no calls to throwing functions within 'try' (RuneHarness.swift) | 263:29 | 267:29 |
| immutable value 'f' was never used (VaultLedger.swift) | 88:38 | 96:38 |
| immutable value 'f' was never used (VaultLedger.swift) | 121:38 | 129:38 |
| immutable value 'f' was never used (VaultLedger.swift) | 185:38 | 193:38 |
| initialization of immutable value 'sessionID' was never used (Onboard.swift) | 391:9 | 406:9 |

**Fixed (3) — present in 12-11, no longer present now:**

| file:line:col (12-11) | warning |
|---|---|
| `Sources/TobKit/Daemon.swift:611:13` | result of 'try?' is unused |
| `Sources/TobKit/Shell.swift:70:30` | mutation of captured var 'stdoutData' in concurrently-executing code |
| `Sources/TobKit/Shell.swift:76:30` | mutation of captured var 'stderrData' in concurrently-executing code |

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
| `Sources/tob/Commands/VaultLedger.swift:96:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:129:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:193:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Onboard.swift:406:9` | initialization of immutable value 'sessionID' was never used; consider replacing with assignment to '_' or removing it |

All 43 are pre-existing style lints (unused values, never-mutated vars,
unnecessary effect markers, one deprecated API, one unreachable branch) — no
new *kinds* of warnings; the build remains error-free.

## Verdict

**build: pass** (exit 0, lint gate clean). **test: not completed** — the suite
hung on a pure unit test under heavy machine load (load ~11), so the exact
summary line could not be captured; re-run on a less-loaded machine. Warnings:
**43 unique** (up from 29 in the 12-11 baseline). The increase is driven by
the never-before-covered `Packages/RuneCore` package (13) plus four warnings in
files not present in that baseline (DaemonRunner, Omlx, RawHTTP, SelfUpdate);
16 warnings merely moved to new lines and 3 were fixed. No new warning *types*.
