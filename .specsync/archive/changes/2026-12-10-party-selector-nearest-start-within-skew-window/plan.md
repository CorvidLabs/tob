# Plan

## Approach

Replace the single "earliest >= anchor-5s" pass with a nearest-start pass
over the same 5s window. One predicate change; no new state; fallback
unchanged.

## Out of scope

- Any change to the fallback (newest-writer) or to the `hc get` anchor.

## Steps

1. Failing-first pin (2s-inside vs 1s-after).
2. Nearest-start predicate.
3. Both shared-cwd pins green; full suite; lint.

## Risks

- Clock-skew tolerance slightly narrows for terminals whose session starts
  3-5s earlier AND whose own session starts >5s after — those now fall to
  the newest-writer fallback, which is the honest answer for a terminal
  whose own session does not exist yet.

## Constraints Consulted

- TOB-9: the pin is failing-first and uses pi's real header shape.
- REQ-core-54's clarified-by history: the change is recorded there, as the
  two earlier Grok findings were.

## Verification

- Full suite green (693/1/0 on main); lint clean.
