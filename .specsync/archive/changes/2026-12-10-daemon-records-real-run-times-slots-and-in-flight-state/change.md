---
id: daemon-records-real-run-times-slots-and-in-flight-state
state: archived
type: feature
base_commit: 4fe3837b3874a7dfcff45742eab61949887192a8
---

# Daemon-records-real-run-times-slots-and-in-flight-state

## Intent

daemon-records-real-run-times-slots-and-in-flight-state

## Affected Canonical Specs

- `daemon`

## Acceptance Criteria

- lastRuns stamps the real finish time (two jobs in one tick read apart, not identical); each run records its schedule slot and the already-done check compares slots (a catch-up finishing before its slot does not double-fire); an in-flight job renders 'running since <time>' + outcome 'running' in the status table, never a false 'never'; old state files without slots keep working

## No-spec Rationale

Not applicable
