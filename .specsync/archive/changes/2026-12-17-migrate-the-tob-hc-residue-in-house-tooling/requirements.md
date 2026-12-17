---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: requirements
---

# Requirements

Canonical requirements touched (deltas in `deltas/core.md`, applied on
approval):

- **REQ-core-40 (modified)** — one line added to the Acceptance Criteria: the
  herdr leg's before/after session counts come from `tob agents --json` (the
  raw `hc` terminal list is retired, TOB-15, q-14-3). The requirement's
  behaviour is otherwise unchanged; the suite stays backend-agnostic (the
  rune leg keeps its run-tag process scan).

No other requirement text changes. The stale "Passthrough commands (`tob
hc`) propagate the child's exit code" line in the Constraints section of
specs/core/requirements.md and the `tob hc` entries in specs/core/testing.md
are pre-existing residue of the q-14-3 retirement (not owned by this change);
they are named in the report for the human/orchestrator.
