---
id: daemon-runs-card-review-fixes-error-chip-newest-first
state: verifying
type: feature
base_commit: 54be197f066da4cabc5635bb2287f8fb8b8944b0
---

# Daemon-runs-card-review-fixes-error-chip-newest-first

## Intent

daemon-runs-card-review-fixes-error-chip-newest-first

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- An error run renders a crit x-error chip and an interrupted run a warn triangle-interrupted chip, never a muted circle; the card reads newest first (pinned by position); the 8-row cap is in the spec; the collector reads a missing state file as no runs; REQ-dashboard-2 covers only the Daemon runs card

## No-spec Rationale

Not applicable
