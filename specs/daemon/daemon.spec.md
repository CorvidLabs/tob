---
module: daemon
version: 1
status: draft
files:
  - Sources/TobKit/Daemon.swift
  - Sources/TobKit/DaemonRune.swift
  - Sources/tob/Commands/Daemon.swift
  - Tests/TobKitTests/DaemonTests.swift

db_tables: []
depends_on: []
---

# Daemon

## Purpose

`tob daemon` (TOB-11) is the resident process that owns scheduled jobs and
drives seats through the harness trait. It reads its jobs from config — the
`[daemon]` table and `[[daemon.jobs]]` entries in the one seats file — and at
each job's `daily@HH:MM` slot spawns the job's seat with the job's task, waits
for the run, records the outcome, and appends one log line. The daemon knows no
domain: it never decides what a job means, only when it runs, which seat runs
it, and what happened. Inputs: the seats file, the harness (`hc`), and the
durable state/log files under the state directory. Outputs: spawned seat runs,
`daemon.log` lines, `daemon-state.json`, and `tob daemon status` tables.
Ownership: the daemon owns scheduling and recording; seats own their own work;
the human owns every gate.

## Public API

### Exported Types

| Type | Description |
|------|-------------|
| `DaemonJob` | One scheduled job: name, seat, `daily@HH:MM` schedule, cwd, task |
| `DaemonConfig` | The `[daemon]` section plus its jobs; state directory and tick |
| `DaemonScheduler` | Pure due/missed-run decisions |
| `DaemonState` | Durable per-job run state (ISO-8601, atomic save) |
| `DaemonRunRecord` | One recorded run: time and outcome |
| `DaemonLock` | PID-checked lock: atomic acquire, tick refresh, own-PID release |
| `DaemonJobResult` | One run's record: outcome, fixed reason class, bounded state-only detail |
| `DaemonRunner` | Generic driver (`DaemonRunner<H>` where `H: Harness`): resolve seat → spawn → wait → record → log |
| `DaemonCore` | The command's testable heart: paths, validation, runDue, status |
| `DaemonError` | Plain, actionable refusals (missing config, invalid job/section, lock) |

### Exported Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `missingConfig` | path | `DaemonError` case | The seats file is missing or unreadable |
| `invalidJob` | name, reason | `DaemonError` case | A job failed validation |
| `invalidSection` | reason | `DaemonError` case | The `[daemon]`/`[[daemon.jobs]]` section is malformed |
| `lockHeld` | path, pid | `DaemonError` case | Another live daemon holds the lock (pid nil when unreadable) |
| `lockUnusable` | path | `DaemonError` case | The lock file cannot be created or inspected |
| `description` | — | `String` | Human-readable plain refusal text |
| `name` | — | `String` | Unique job name |
| `seat` | — | `String` | Seat the job drives |
| `schedule` | — | `String` | `daily@HH:MM` local-time schedule |
| `cwd` | — | `String` | Working directory the seat runs in |
| `task` | — | `String` | Task prompt handed to the seat |
| `scheduleTime` | — | `(hour, minute)?` | Parsed schedule time, nil when malformed |
| `validate` | — | `String?` | Plain refusal reason, or nil when the job is valid |
| `jobs` | — | `[DaemonJob]` | The configured `[[daemon.jobs]]` jobs |
| `stateDirectory` | — | `String?` | Optional override for the state directory |
| `tickSeconds` | — | `Int` | Resident tick interval in seconds |
| `defaultTickSeconds` | — | `Int` | Default tick: 30 |
| `minimumTickSeconds` | — | `Int` | Smallest accepted tick: 5 |
| `configFileURL` | env | `URL` | The seats-file path the config is read from |
| `load` | env | `DaemonConfig` (throws) | Parse `[daemon]` + `[[daemon.jobs]]` from the seats file; refuse plainly on any problem |
| `dueJobs` | now, calendar, jobs, lastRuns | `[DaemonJob]` | Pure due/missed-slot decisions (REQ-daemon-5) |
| `at` | — | `Date` | When the run was recorded (ISO-8601) |
| `outcome` | — | `String` | Fixed outcome class |
| `lastRuns` | — | `[String: Date]` | Job name → last scheduled fire |
| `lastOutcomes` | — | `[String: DaemonRunRecord]` | Job name → last run record |
| `Load` | — | `enum` | Classification of a state read |
| `missing` | — | `Load` case | No state file yet |
| `loaded` | — | `Load` case | A decoded state |
| `corrupt` | — | `Load` case | Unreadable state — never treated as empty |
| `loadClassified` | url | `Load` | Read and classify the state file |
| `save` | url | `Void` (throws) | Atomic write of the state file |
| `staleAfterSeconds` | — | `TimeInterval` | Age after which a lock is stale (24h) |
| `url` | — | `URL` | Lock file URL |
| `acquire` | url, now | `DaemonLock` (throws) | Atomic single-instance acquisition (REQ-daemon-3) |
| `refresh` | now | `Void` | Refresh the holder's timestamp each tick |
| `release` | — | `Void` | Remove the lock only while it still names the releasing process |
| `job` | — | `String` | Job name of the result |
| `reason` | — | `String?` | Fixed reason class, nil on success |
| `detail` | — | `String?` | Bounded, single-line, state-only detail (never logged) |
| `logLine` | now | `String` | The one log line: timestamp, job, seat, schedule, outcome |
| `config` | — | `DaemonConfig` | The daemon config |
| `harness` | — | `H` | The harness used to spawn seats |
| `stateURL` | — | `URL` | Daemon state file URL |
| `logURL` | — | `URL?` | Daemon log file URL |
| `jobTimeout` | — | `TimeInterval` | Per-job wait timeout |
| `env` | — | `[String: String]` | Environment for spawned seats |
| `runOnce` | now, calendar | `[DaemonJobResult]` (throws) | One due-check-and-run pass over all jobs |
| `stateDirectoryURL` | env, config | `URL` | Resolved state directory (default `~/.local/state/tob`) |
| `stateFileURL` | env, config | `URL` | `daemon-state.json` URL |
| `lockFileURL` | env, config | `URL` | `daemon.lock` URL |
| `logFileURL` | env, config | `URL` | `daemon.log` URL |
| `validationProblems` | config, env | `[String]` | Every job and seat validated before anything spawns (REQ-daemon-2) |
| `runDue` | config, env, harness, urls, now | `[DaemonJobResult]` (throws) | One lock-held due-check; backs `--once` and the resident tick |
| `statusTable` | config, stateURL | `String` | The `status` table |
| `plain` | error | `String` | Plain message for any error |
| `init` | varies | memberwise | Value initializers for the config, job, state, lock, result and runner types |

## Invariants

1. One daemon instance per state directory: acquisition is atomic
   (O_CREAT|O_EXCL); a live holder with a fresh lock always refuses others; a
   dead PID's lock, or one past the 24h window, is reclaimed; release removes
   the file only while it still names the releasing process.
2. A job runs at most once per daily slot; a slot missed while the daemon was
   down is caught up exactly once, and never twice.
3. A job whose seat does not resolve — or any invalid job — is refused before
   anything is spawned, with one plain message naming the job and the fix.
4. Every log line is exactly one line carrying only timestamp, job, seat,
   schedule, outcome, and a fixed reason class; task text, cwd, seat output,
   and environment never reach the log.
5. The daemon is domain-free: jobs are config; no job name, seat, or task is
   special-cased in code.
6. A corrupt state file is reported (`state-corrupt`) and recovered from,
   never silently treated as empty (which would re-fire every job).

## Behavioral Examples

### Scenario: Missed-slot catch-up

- **Given** a `daily@10:00` job last run two days ago, and the daemon restarts at 08:00
- **When** the due-check runs
- **Then** yesterday's missed slot is due exactly once; after the catch-up run, today's 10:00 slot is still due at 10:30, and nothing is due the same day twice

### Scenario: Failed run stays out of the log

- **Given** a job whose seat returns `.message("secret task text\nsecond line")`
- **When** the run is recorded
- **Then** the log line is exactly one line containing job/seat/schedule/outcome and no seat output; the detail survives only in `daemon-state.json`, single-line and bounded to 200 characters

### Scenario: Unknown seat refuses before spawning

- **Given** a job naming a seat that does not resolve
- **When** `tob daemon --once` runs
- **Then** it exits non-zero with `job <name>: seat '<seat>' does not resolve — …`, and no seat is spawned

### Scenario: Second daemon refuses

- **Given** a resident daemon holding `daemon.lock` with a fresh, refreshed lock
- **When** a second `tob daemon` starts
- **Then** it exits non-zero naming the lock path and the live PID; the holder's lock is never deleted by another process

## Error Cases

| Condition | Behavior |
|-----------|----------|
| Seats file missing/unreadable | `daemon config not found: <path>` + fix hint; exit 1 |
| Job missing name/seat/task, or bad schedule | Refused at load; one message naming the job and the fix |
| Duplicate job name | Refused at load |
| Non-integer or too-small `tick_seconds` | Refused at load (`daemon config is invalid: …`) |
| Misspelled job table (`[[daemons.jobs]]`) | Refused at load, naming the correct table |
| `[[daemon.jobs]]` entry without a name | Refused at load (never silently dropped) |
| Lock held by a live process | `another tob daemon holds the lock: <path> (pid N is alive…)`; exit 1 |
| Lock holder's PID unreadable | Refusal without a PID; wait or inspect |
| State directory unwritable | `cannot create or inspect the daemon lock`; exit 1 |
| Corrupt `daemon-state.json` | One `state-corrupt reason=starting-fresh` log line; runs continue from empty state |
| Seat unresolved / spawn failed / wait failed | Outcome `error` with fixed reason class in the log; bounded detail in state; other jobs still run |
| DST-nonexistent local time | Fires at the shifted time that day (documented limitation, not a refusal) |

## Dependencies

### Consumes

| Module | What is used |
|--------|-------------|
| core | `Harness` trait, `HerdrHarness`, `HcClient`, `HarnessSpawnOptions`, `Outcome`, `HarnessTurn` |
| core | `SeatsConfig` (seat roster resolution), `SeatsSeat`, `SeatsError` |
| core | `AgentCommandHarness.spawnName`, `TobKit.resolvedHomeDirectory` |

### Consumed By

| Module | What is used |
|--------|-------------|
| core (CLI) | `tob daemon` / `run` / `status` subcommands |

## Change Log

| Date | Author | Change |
|------|--------|--------|
| 2026-12-05 | pi (orchestrator) | Initial contract and implementation (TOB-11); review fixes: lock refresh/atomicity/own-PID release, slot-based catch-up, fixed reason vocabulary, classified state load, config refusal hardening, DaemonCore seam |