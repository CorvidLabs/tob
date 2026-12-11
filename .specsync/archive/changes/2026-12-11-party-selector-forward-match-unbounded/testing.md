# Testing

- Full suite: 694 tests, 1 skipped, 0 failures; lint clean.
- Pins: `testSelectorMatchesASessionStartedLongAfterTheTerminal` (anchor+10s;
  failed at the two-sided window — red-verified by hand — passes at the fix);
  the Grok round-5 steal pin and the shared-cwd skew pin both stay green
  (PartyDpsTests 21/0).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 (selector clause) | Red-verified failing-first pin at anchor+10s; all prior selector pins green; suite 694/1/0; lint clean. |
