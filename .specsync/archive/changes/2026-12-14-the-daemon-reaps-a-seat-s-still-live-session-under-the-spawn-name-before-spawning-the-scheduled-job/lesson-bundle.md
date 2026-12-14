# Lesson bundle: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The daemon reaps a seat's still-live session under the spawn name before spawning the scheduled job
- **Kind**: BugFix
- **Specs**: daemon
- **Paths**: Sources/TobKit/DaemonRunner.swift, Tests/TobKitTests, INTENT.md, hi/daemon.md, changelog.d/2026-12-14-daemon-reap-before-spawn.md, knowledge/journal/2026-12-13-readme-stranger-lens-recheck-tob-0-6-0-pass-3.md, specs/daemon
- **Acceptance**: AC1: before spawning a seat's scheduled job, the daemon finds a live session named tob-<seat> and tears it down through the seat's harness (idempotent kill). AC2: if the reap fails, the slot settles error with the sanitized reason; no crash, no unhandled throw. AC3: the spawn then proceeds under the freed name and the scheduled slot runs.

## Evidence

- Verification commit: `f217410daea7fb27408775522b99a42d4e184f5b`
- Base commit: `8eaa872ca9a2916df48f104c575f1f840449b21d`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

# Context

# Context

Root-caused 2026-14-12: daemon jobs spawn seats under fixed names tob-<seat> (AgentCommandHarness.spawnName); a prior still-live session holds the name, hc refuses (exit 1, no JSON kind), and every later slot for that seat errors spawn-failed (observed 2026-12-10..13 for bonsai + weekly-facts). Leif approved the scope in pi chat ("i approve", 2026-12-14).
# Context

Root-caused 2026-12-14: daemon jobs spawn seats under fixed names tob-<seat> (AgentCommandHarness.spawnName); a prior still-live session holds the name, hc refuses (exit 1, no JSON kind), and every later slot for that seat errors spawn-failed (observed 2026-12-10..13 for bonsai + weekly-facts). Leif approved the scope in pi chat ("i approve", 2026-12-14).

## From the change's testing.md

# Testing

Red-first: testRunnerReapsAStillLiveSessionUnderTheSpawnNameBeforeSpawning and
testRunnerSettlesSlotErrorWhenTheReapFailsAndStillSpawnsNot failed against the
unmodified runner (no reap happened; the collision would have reproduced). Green after
the reap in runJob. testRunnerSpawnsDirectlyWhenNoSessionHoldsTheSpawnName guards the
negative (a different-name live session is never touched). Full suite: 854 tests,
0 failures, 1 skipped.

## Where these lessons go

- `specs/daemon/context.md`
