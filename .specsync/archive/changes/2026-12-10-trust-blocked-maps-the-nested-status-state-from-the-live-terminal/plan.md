---
change: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
artifact: plan
---

# Plan

## Approach

1. HarnessRunResult: add optional nested status {state} decoding + isBlocked.
2. launchPlan: decode.state == blocked -> decoded.isBlocked.
3. Tests: the nested-shape pin (live capture JSON -> .blocked) and the
   narrowed error pin (working status + refusal -> .error).

## Out of scope

- The runner-policy remote-uses fix: separate change (ci module).

## Steps

1. Implement; filtered tests; full suite; check --commit; review (ask Leif
   first); ship.

## Constraints consulted

- HI TOB-6 (plain non-zero failures); TOB-9 (real-behaviour tests).
- Grok round-4 report: the live capture JSON and the pinned-test lines.
- The re-baseline lesson: the delta body is built from the CURRENT canonical
  REQ-core-54 block, whole-block rewrite.

## Risks

- Older hc shapes without a status object: the nested decode is optional and
  lenient; the fake-hc pins keep the old shapes passing.
