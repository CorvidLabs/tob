---
spec: quest.spec.md
---

## User Stories

- As a maintainer, I want this module's contract captured clearly so changes can be reviewed against stable behavior.

## Acceptance Criteria

- Define acceptance criteria from the module's source behavior and user-facing responsibilities.

## Constraints

- Capture performance, compatibility, security, and compliance constraints that apply to this module.

## Out of Scope

- List behaviors or responsibilities intentionally handled by other modules.

### REQ-quest-1

Quest subquest help text and doc comments SHALL name the subquest worker as
a seats-config seat name (for example `qwen | bonsai | none`), never a
retired seat. This is a documentation-wording contract: `tob quest sub`'s
behavior (the worker value is stored verbatim) is unchanged.

**Acceptance Criteria:**

1. `tob quest sub --help` shows the seats-config wording; no retired seat
   name (`flint`) appears in quest help text or doc comments.

