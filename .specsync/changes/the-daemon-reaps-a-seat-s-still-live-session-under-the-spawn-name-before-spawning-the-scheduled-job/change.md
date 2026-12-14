---
id: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
state: verifying
type: bug_fix
base_commit: 8eaa872ca9a2916df48f104c575f1f840449b21d
---

# The daemon reaps a seat's still-live session under the spawn name before spawning the scheduled job

## Intent

the daemon reaps a seat's still-live session under the spawn name before spawning the scheduled job

## Affected Canonical Specs

- `daemon`

## Acceptance Criteria

- AC1: before spawning a seat's scheduled job, the daemon finds a live session named tob-<seat> and tears it down through the seat's harness (idempotent kill). AC2: if the reap fails, the slot settles error with the sanitized reason; no crash, no unhandled throw. AC3: the spawn then proceeds under the freed name and the scheduled slot runs.

## No-spec Rationale

Not applicable
