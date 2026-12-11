# Plan

## Approach

Three buckets: within ±5s nearest wins; beyond +5s earliest wins; beyond -5s
skipped. Fallback unchanged. Failing-first pin at anchor+10s, red-verified
by hand at the pre-fix tree.

## Out of scope

- Any fallback change.

## Steps

1. Pin (red at pre-fix). 2. Selector buckets. 3. All party pins + suite + lint.

## Risks

- None beyond the selector itself; all prior pins keep passing.

## Constraints Consulted

- TOB-9 failing-first; REQ-core-54's clarified-by history records each
  external finding (rounds 3, 4, 5 and now this review round).

## Verification

- Full suite green; lint clean.
