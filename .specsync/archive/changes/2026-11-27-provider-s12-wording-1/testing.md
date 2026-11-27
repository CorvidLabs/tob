# Testing
rg confirms no stale "§4's precedence" and no §11-as-slice reference; specsync check green.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-10 | rg output shows zero stale references; git diff shows exactly two changed lines |
