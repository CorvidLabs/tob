---
id: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
state: verifying
type: feature
base_commit: f66da3ded59a86b1011b1f70cebe0b522090085b
---

# Tob daemon: a resident tob process that owns scheduled jobs and drives seats through the harness trait (TOB-11)

## Intent

tob daemon: a resident tob process that owns scheduled jobs and drives seats through the harness trait (TOB-11)

## Affected Canonical Specs

- `daemon`
- `core`

## Acceptance Criteria

- tob daemon runs in the foreground as a resident process: it reads job definitions from tob.toml, spawns the bound seat with the job's task prompt through the harness trait at its scheduled time, waits for completion, and appends one log line per run; a missing config, unknown seat, or failed job exits non-zero with a plain message (TOB-2/TOB-6); no secret is ever printed (TOB-4); a second concurrent daemon refuses to start

## No-spec Rationale

Not applicable
