# Plan

## Approach

Text-only renames inside four already-materialized requirement blocks; no
behavior change (the code already matches).

## Steps

1. Write the deltas (core: REQ-core-2/9/18; dashboard: REQ-dash-2).
2. Approve, verify, review, ship within PR #99.

## Risks

- delta/heading mismatches — mitigated by copying the exact SHALL sentences
  and changing only the seat names.

## Constraints consulted

- The swap change's AC: no live block directs a user to the retired seats.
