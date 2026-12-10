---
change: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
artifact: requirements
---

# Requirements

### REQ-ci-1 — YAML-real two-phase enforcement

See deltas/ci.md for the full amended text: every job in every workflow
(.yml and .yaml) is checked against the phase; unresolvable runs-on,
unparsable files and a missing parser fail closed.

Acceptance Criteria:

- Private + any hosted job anywhere (any form, any name) → guard fails
  (verified against the constructed bypass trees).
- Public + any self-hosted runs-on in any form → guard fails (verified).
- Unresolvable runs-on / unparsable file / missing parser → guard fails.
