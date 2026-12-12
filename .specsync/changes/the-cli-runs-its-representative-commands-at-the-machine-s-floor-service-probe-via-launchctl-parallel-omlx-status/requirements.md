---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: requirements
---

# Requirements

- REQ-core-cli-latency-1: the CLI's representative commands run at the machine's
  floor — launchctl-based service probe, concurrent omlx status gathers, raw
  POSIX-socket transport for plain http (EINTR-safe, honest throws), byte-identical
  behavior, suite ≤ 55ms sum-of-mins (delivered: 47.8ms, −94.4% from 861ms).
  Acceptance criteria AC1–AC5 and source are in the delta
  (`deltas/core.md`) and materialize into `specs/core/requirements.md`.

Traceability: criterion TOB-23 (hi/tob.md) → this change.