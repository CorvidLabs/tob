# Lesson bundle: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob daemon: a resident tob process that owns scheduled jobs and drives seats through the harness trait (TOB-11)
- **Kind**: Feature
- **Specs**: daemon, core
- **Paths**: Sources/TobKit/Daemon.swift, Sources/tob/Commands/Daemon.swift, Tests/TobKitTests/DaemonTests.swift, specs/daemon/daemon.spec.md, changelog.d/2026-12-05-tob-daemon.md, .chough/cases/daemon.jobs.cases.toml, README.md, INTENT.md, Sources/tob/Tob.swift, hi/tob.md
- **Acceptance**: tob daemon runs in the foreground as a resident process: it reads job definitions from tob.toml, spawns the bound seat with the job's task prompt through the harness trait at its scheduled time, waits for completion, and appends one log line per run; a missing config, unknown seat, or failed job exits non-zero with a plain message (TOB-2/TOB-6); no secret is ever printed (TOB-4); a second concurrent daemon refuses to start

## Evidence

- Verification commit: `b8daa9eb5426dfa7df099b4d3b081c79d9918849`
- Base commit: `f66da3ded59a86b1011b1f70cebe0b522090085b`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

# Context

Leif, 2026-12-05, in pi chat: "i mean tob shouild be the daemon and then it
drive all of it" (captured as TOB-11). Tonight's Notion library maintenance
grew an ad-hoc launchd wrapper script (`notion-delta-job.sh`) that hand-rolls
spawn/wait/link-fix logic — exactly the shell glue TOB-8 says belongs in tob.
The daemon makes tob the resident process that owns scheduled jobs and drives
seats through the existing harness trait, so jobs are config, not scripts.

Facts established tonight:
- Herdr Core (`hc`) is the harness backend; `HerdrHarness` already implements
  spawn/send/read/wait/ls/kill.
- Seats are declared in the user's home seats file `.config/tob/tob.toml`, under `[seats.<name>]`.
- The first consumer is the Notion library delta job: daily at 10:00, seat
  `vault-librarian`, cwd `<redacted:home-path>`, task text naming
  delta.json and the no-trash rule.
- launchd supervises (`KeepAlive`); the daemon must be foreground, single
  instance, and honest about failures (TOB-2/TOB-6).

## From the change's design.md

# Design

```
tob daemon (foreground, launchd KeepAlive)
  └─ DaemonRunner
       ├─ config: [daemon] { log, state, tick_seconds }
       │          [[daemon.jobs]] { name, seat, schedule="daily@HH:MM", cwd, task }
       ├─ DaemonScheduler (pure): (now, lastRuns) -> due jobs (incl. missed-run catch-up)
       ├─ Harness trait (HerdrHarness in production, stub in tests): spawn + wait
       ├─ lock: .local/state/tob/daemon.lock under the user's home (PID, 24h stale reclaim)
       └─ state: .local/state/tob/daemon-state.json under the user's home (last run per job)
```

Boundaries: the daemon knows nothing about Notion or any domain — jobs are
config text. Seats are resolved through the existing seat config; the daemon
never shells out to anything except through the Harness trait. Secrets: the
daemon prints and logs only job name, seat, schedule, and outcome.

## From the change's testing.md

# Testing

- Unit: DaemonScheduler due/missed-run decisions across clock boundaries;
  DaemonLock acquire/refresh/reclaim; log hygiene (sanitize bounds detail to
  200 chars, single line, state-file-only).
- Cases: .chough/cases/daemon.jobs.cases.toml — five cases, 19 bound test
  names, each command run for real at HEAD: missed-slot 5/0, seat-refusal 2/0,
  lock-refusal 4/0, log-hygiene 4/0, config-refusal 4/0 (all exit 0).
- Handler: tob daemon --once and status through the real command entry with a
  temporary config — missing config exits 1 with one plain message (verified
  by hand on the real binary); the pinned handler test rides with the shipped
  suite (TOB-9).
- Full suite at HEAD: 545 tests (with the real-path handler test), 1 skipped (OnboardLive environmental), 0
  failures; DaemonTests 26/26. Lint clean. chough cases check exits 1 only on
  REQ-daemon-5 being unmaterialized pre-approval (expected while draft).
- Commands: swift build, swift test, python3 tools/lint_limits.py.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-daemon-1 | DaemonTests runner end-to-end against a stub harness: due job spawns through the harness trait, waits, appends one log line (DaemonTests suite green at HEAD); seat-refusal case proves no spawn on refusal | pass |
| REQ-daemon-2 | config-refusal case 4/0: unknown seat / malformed schedule refuses before any spawn with the job named | pass |
| REQ-daemon-3 | lock-refusal case 4/0: second concurrent start refuses; stale lock reclaims after 24h | pass |
| REQ-daemon-4 | real-path handler test ed1aff4: --once evaluates and exits, status prints jobs without spawning; hand-verified on the real binary | pass |
| REQ-daemon-5 | missed-slot case 5/0: job whose time passed while stopped runs exactly once on next start | pass |
| REQ-daemon-6 | log-hygiene case 4/0: sanitize bounds to 200 chars, single line, no task text or seat output | pass |
| REQ-daemon-7 | full suite green at HEAD (545/1/0 with the handler test); runner end-to-end with a stub harness + real command handler with a temporary config | pass |

## Where these lessons go

- `specs/daemon/context.md`
- `specs/core/context.md`
