# Testing

- Full suite on this branch (main 692 + the new pin): 693 tests, 1 skipped,
  0 failures; lint clean. (The q-12 slice-1 branch independently counts 698
  with its 5 new tests; the branches merge cleanly.)
- Pins: `testSelectorNeverLetsTheSkewLookbackStealAnEarlierSession`
  (failing-first: failed at the merged code, passes at the fix),
  `testPartySeatsSharedCwdTerminalsGetTheirOwnSessionRates` (skew tolerance
  survives), the UTF-8 edge pin still green.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 (selector clause) | The failing-first pin failed at the merged #115 predicate and passes at the nearest-start fix; the original shared-cwd pin (session 1s before its terminal) still passes; full suite green; lint clean. |
