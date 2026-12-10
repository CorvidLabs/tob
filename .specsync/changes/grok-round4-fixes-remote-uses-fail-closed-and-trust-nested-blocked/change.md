---
id: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
state: verifying
type: bug_fix
base_commit: 54cdefb6d297f5a9a995a3b51145f36d3074e442
---

# Grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked

## Intent

grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- A remote reusable-workflow call fails the guard in both phases (fixture verified); local ./ callees pass with their callee checked; the 12-fixture metadata replay is green and cannot pass vacuously

## No-spec Rationale

Grok round-4 MAJOR A: remote reusable-workflow uses: callees are never scanned — fail closed in both phases
