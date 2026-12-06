# Plan

## Approach

Seat renames inside four live requirement blocks (REQ-core-2/9/18, REQ-dash-2
plus its team-mapping sibling), plus two module-prefixed ID renames
(REQ-dash-2 → REQ-dashboard-2, REQ-dash-5 → REQ-dashboard-5) and the filled
companion scaffolds (context/tasks/spec docs for core and dashboard). No
behavior change: the code already matches.

## Steps

1. Write the deltas (core: REQ-core-2/9/18; dashboard: REQ-dash-2).
2. Approve, verify, review, ship within PR #99.

## Risks

- delta/heading mismatches — mitigated by copying the exact SHALL sentences
  and changing only the seat names.

## Constraints consulted

- The swap change's AC: no live block directs a user to the retired seats.
