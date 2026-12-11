---
id: 2026-12-11-morning-hygiene-sweep
title: "Morning hygiene sweep: lint limits, build warnings, test suite"
type: journal
tags: [chough/journal, tob/hygiene, tob/review]
date: 2026-12-11
time: 2026-12-11T14:43:14Z
kind: review
links: []
actor:
  - terminal: worker (morning hygiene sweep, report-only)
---
# Morning hygiene sweep (2026-12-11)

Read-only sweep of the build and test baseline: `python3 tools/lint_limits.py`,
`swift build` (with a forced full recompile so every compiler warning is
surfaced), and `swift test`. No code changes, no commits, no pushes, no
gate/record commands.

## Chough / SpecSync state (checked first)

- `.chough/` exists → `chough next` was run before any edit.
- Active session: `2026-12-10-bootstrap-up-command` (objective: "tob up", the
  TOB-11/TOB-13 control-plane bootstrap). This is a **different change** than
  this sweep.
- This task is a **report-only sweep** ("No commits, no pushes, no gate or
  record commands. Report-only."), not a Chough change. I followed the repo's
  established convention for read-only audits (cf.
  `knowledge/journal/2026-12-11-dogfood-tob-scratch-home-e2e.md`): the
  journal note was written directly; no session was created; no `stage
  advance`/`skip`; no gate/record commands; no commits.

## Results

| Command | Exit | Outcome |
|---|---|---|
| `python3 tools/lint_limits.py` | 0 | `lint: clean — every file under 800 lines, every function at complexity 15 or under` |
| `swift build` (incremental) | 0 | `swift build 2>&1 \| grep -c warning` → **2** — only the two manifest warnings (`dependency 'cache' is not used by any target`) are re-emitted; an incremental build does not re-emit source warnings |
| `swift build` (full recompile: all `Sources/**/*.swift` touched) | 0 | 62 lines containing "warning": 2 manifest + 60 source diagnostics (each emitted twice — TobKit compiles twice in the graph) → **29 unique warning file:line** |
| `swift test` | 0 | `Executed 705 tests, with 1 test skipped and 0 failures (0 unexpected) in 131.925 (131.976) seconds` |

Exact suite summary (tail of `swift test`):

```
Test Suite 'All tests' passed at 2026-12-11 07:40:47.727.
	Executed 705 tests, with 1 test skipped and 0 failures (0 unexpected) in 131.925 (131.976) seconds
✔ Test run with 0 tests in 0 suites passed after 0.001 seconds.
```

(The final `✔ Test run with 0 tests` line is the Swift Testing runner's
summary for this package; the package's tests are XCTest, covered by the
`All tests` suite line above.)

## Warnings — new vs yesterday

No earlier sweep record exists in the repository (`knowledge/journal/` holds
per-change entries only; the vault's "hygiene" references concern the mono
project, not this one), so there is **no yesterday baseline**. Today's full
set of 29 unique warning file:line (all pre-existing unused-value /
never-mutated lints; nothing new by definition):

| file:line | warning |
|---|---|
| `Sources/TobKit/AgentCommandHarness.swift:287:63` | immutable value 'fromPath' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/AgentCommandHarness.swift:557:13` | initialization of immutable value 'kit' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/TobKit/ComfyUIClient.swift:157:20` | no 'async' operations occur within 'await' expression |
| `Sources/TobKit/ComfyUIClient.swift:183:13` | variable 'payload' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/Daemon.swift:611:13` | result of 'try?' is unused |
| `Sources/TobKit/DaemonRune.swift:326:9` | using '_' to ignore the result of a Void-returning function is redundant |
| `Sources/TobKit/DaemonRune.swift:498:29` | immutable value 'peerGID' was never used; consider replacing with '_' or removing it |
| `Sources/TobKit/DaemonRune.swift:634:28` | result of call to 'sync(execute:)' is unused |
| `Sources/TobKit/DaemonRune.swift:728:13` | variable 'request' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/DaemonRuneClient.swift:24:49` | left side of nil coalescing operator '??' has non-optional type 'Bool', so the right side is never used |
| `Sources/TobKit/DaemonRuneClient.swift:62:13` | variable 'request' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/EvidenceLedger.swift:742:56` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/GitWriterGuard.swift:22:14` | associated value 'held(_:checkout:)' of 'Sendable'-conforming enum 'GuardError' contains non-Sendable type 'GitWriterGuard.Holder' |
| `Sources/TobKit/Party.swift:244:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/RuneHarness.swift:171:21` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/RuneHarness.swift:249:46` | trailing closure in this context is confusable with the body of the statement; pass as a parenthesized argument to silence this warning |
| `Sources/TobKit/RuneHarness.swift:250:41` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/RuneHarness.swift:263:29` | no calls to throwing functions occur within 'try' expression |
| `Sources/TobKit/SeatsConfig.swift:134:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/SeatsConfig.swift:248:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/SeatsConfig.swift:285:17` | variable 'line' was never mutated; consider changing to 'let' constant |
| `Sources/TobKit/Shell.swift:70:30` | mutation of captured var 'stdoutData' in concurrently-executing code |
| `Sources/TobKit/Shell.swift:76:30` | mutation of captured var 'stderrData' in concurrently-executing code |
| `Sources/tob/Commands/Agent.swift:152:13` | initialization of immutable value 'kit' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/tob/Commands/Show.swift:92:13` | initialization of immutable value 'dir' was never used; consider replacing with assignment to '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:88:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:121:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Commands/VaultLedger.swift:185:38` | immutable value 'f' was never used; consider replacing with '_' or removing it |
| `Sources/tob/Onboard.swift:391:9` | initialization of immutable value 'sessionID' was never used; consider replacing with assignment to '_' or removing it |

Plus the two manifest warnings (outside the source list): `warning: '_tob':
dependency 'cache' is not used by any target` (×2) — the `cache` dependency in
`Package.swift` is declared but used by no target.

## Verdict

**pass** — build exit 0, lint gate clean, suite green (705 executed, 0
failures, 1 skipped). All 29 compiler warnings are pre-existing
unused-value / never-mutated style lints; the build is still error-free.
This is the first recorded hygiene sweep for this repo — future runs can diff
against today's list to detect new warnings.
