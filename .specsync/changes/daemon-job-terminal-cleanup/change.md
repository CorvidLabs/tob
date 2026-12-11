---
id: daemon-job-terminal-cleanup
state: verifying
type: feature
base_commit: 07b7db377983351c01289eeb7ee26f28147d467d
---

# Daemon-job-terminal-cleanup

## Intent

daemon-job-terminal-cleanup

## Affected Canonical Specs

- `daemon`

## Acceptance Criteria

- After a settled daemon job run (any wait outcome) the harness records a kill of the spawned session; a wait failure also kills; a kill failure never changes the recorded outcome; a spawn failure kills nothing and writes one sanitized stderr line naming the job and the error, with no task text; swift test pins all of these (DaemonTests, stub harness)

## No-spec Rationale

Not applicable
