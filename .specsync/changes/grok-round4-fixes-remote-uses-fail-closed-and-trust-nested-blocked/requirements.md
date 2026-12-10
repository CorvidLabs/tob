---
change: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
artifact: requirements
---

# Requirements

### REQ-ci-1 — remote reusable calls fail closed

Full amended text in deltas/ci.md.

Acceptance Criteria:

- A remote reusable-workflow call fails the guard in BOTH phases with a
  plain violation naming the job and callee.
- A local ./ call passes with its callee checked on its own.
- The metadata-driven replay over all fixtures is green and cannot pass
  vacuously (empty directory fails closed).
