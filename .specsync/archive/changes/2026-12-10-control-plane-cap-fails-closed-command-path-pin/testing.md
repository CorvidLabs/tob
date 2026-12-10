# Testing

- Full suite: 702 tests, 1 skipped, 0 failures; lint clean.
- Pins: `testCapUnknownRefusalNamesTheCapAndTheDeadSource`,
  `testHarnessRunAtTheCapRefusesAtTheCommandLineWithoutClaimingTheGuard`
  (real binary, max_live=0, no hc, exit 1, zero writer-guard records),
  `testQuotedMaxLiveIsAccepted`.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | The fail-closed pins and the command-path subprocess pin pass; full suite 702/1/0; lint clean. |
