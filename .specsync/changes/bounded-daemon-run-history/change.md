---
id: bounded-daemon-run-history
state: verifying
type: feature
base_commit: 6d493fc7f9f87bf7f71efcc0e7db7d50d18f6a0b
---

# Bounded daemon run history

## Intent

bounded daemon run history

## Affected Canonical Specs

- `daemon`

## Acceptance Criteria

- daemon-state.json keeps up to 50 run records (job, real finish time, outcome, slot), oldest first, newest kept; a state file with no history key loads as an empty history and not as corrupt; tob daemon status prints a recent runs section with the five newest records and prints no such section when the history is empty; an interrupted in-flight marker is cleared and records no run; swift test 0 failures; tools/lint_limits.py clean.

## No-spec Rationale

Not applicable
