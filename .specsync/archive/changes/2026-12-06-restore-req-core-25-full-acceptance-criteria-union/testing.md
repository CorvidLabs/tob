# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-25 | Canonical AC set restored (spec text at head matches the union delta); specsync check green with 100% LOC coverage | pass |

The AC lines are backed by the tests already shipped in this PR: SeatsConfigTests +
HarnessRealPathTests (override + refusal), OnboardTests (template load, roster
resolve, never-overwrite), TobCommandTests (seat list, unknown harness).
