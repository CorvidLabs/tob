---
change: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
artifact: plan
---

# Plan

## Approach

1. scripts/runner-policy.py: stdlib + PyYAML; walks jobs.*.runs-on in every
   .yml/.yaml; phase-aware; fail-closed.
2. ci.yml guard steps call the script (private step no longer looks only at
   release.yml — every job in every workflow is checked).
3. Verified in-tree against the round-3 bypass shapes: b7 (quoted block
   list), b10 (folded scalar), b11 (matrix flow), b4 (hosted ci job while
   private), b9 (.yaml) — all exit 1; the current tree passes private and
   correctly fails public.

## Out of scope

- The public visibility switch itself; the spec-sync content-loss guard
  (separate repo).

## Steps

1. Implement; replay bypass shapes; full suite; check; review (ask Leif
   first); ship.

## Risks

- PyYAML missing on a future runner: the script exits 2 and the step fails
  (fail-closed), with a plain install hint.
- Reusable-workflow call targets are separate files and are scanned
  themselves when present in the repo.
