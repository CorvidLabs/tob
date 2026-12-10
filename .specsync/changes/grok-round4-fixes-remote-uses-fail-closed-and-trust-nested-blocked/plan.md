---
change: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
artifact: plan
---

# Plan

## Approach

1. runner-policy.py: on a uses: value, ./ prefixes skip; anything else is a
   violation in both phases naming the callee.
2. Fixtures: remote-uses-public (reject both phases), local-uses-ok (pass
   private with self-hosted callee, reject public), local-uses-public-ok
   (pass public).
3. ci.yml replay step: read expected.json per fixture (phase + expectation);
   reject requires rc=1, a job-named violation, no traceback.

## Out of scope

- The documented residual prefix gap (a self-hosted runner labelled inside
  the ubuntu-/macos-/windows- space) — inherent to label routing, documented.
- The trust-dialog fix: separate change in core.

## Steps

1. Implement; verify all 12 fixtures + real tree both phases; full suite;
   check --commit; review (ask Leif first); ship.

## Constraints consulted

- HI TOB-6 (plain non-zero failures) — every violation names the job.
- Grok round-4 report (2026-12-10): the exact bypass trees and lines.
- corvid-agent PR-#111 review history: the reject-shape assertion format.

## Risks

- A repo with a legitimate remote reusable workflow can no longer pass the
  guard without vendoring it locally — accepted: the policy governs what the
  tree provably says; a remote callee is unprovable either way.
