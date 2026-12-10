---
id: dashboard-daemon-runs-panel
state: verifying
type: feature
base_commit: a3c7a0eae6cf5a15e9dd6ddd61cacf5de598469c
---

# Dashboard-daemon-runs-panel

## Intent

dashboard-daemon-runs-panel

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- The dashboard renders a Daemon runs panel from the daemon's bounded run history: job, outcome chip (icon + label), real finish time; no panel when no history; job names HTML-escaped; the collector reads daemon-state.json leniently (no history key = no runs, never corrupt)

## No-spec Rationale

Not applicable
