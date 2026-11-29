---
change: ci-sync-test-gated-author-and-cross-run-dedup
artifact: testing
---

# Testing

## Evidence

- `swift build` (debug): exit 0, build complete.
- `swift build --build-tests`: exit 0, build complete, 0 errors.
- `swift test --filter TobKitTests.TobCommandTests`: 40 tests, 0 failures, exit 0.
- `swift test` (full suite): 374 tests, 0 failures, exit 0.
- `fledge run test`: exit 0, 374 tests, 0 failures (53.1s).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-39 | `Tests/TobKitTests/TobCommandTests.swift`: `testLedgerCISyncPaysOnceForAGreenRunThroughFakeGh` (green run + PR changed-files read pays once); `testLedgerCISyncNoTestGreenRunRecordsHonestNAndWritesNoRow` (no-test run → honest n/a, no row); `testLedgerCISyncUnknownAuthorRefusesTheAwardAndWritesNoRow` (`--author nobody` → stderr refusal, no row); `testLedgerCISyncSecondSyncAgainstTheLedgerAppendsNoRow` (second sync → no duplicate row); full suite green |

## Coverage of the acceptance criteria

- A green run whose work added tests pays the authoring seat once — covered by
  `testLedgerCISyncPaysOnceForAGreenRunThroughFakeGh` (fake `gh` green run + PR
  changed-files read; one row).
- A green run with no test additions records an honest n/a line, no row — covered
  by `testLedgerCISyncNoTestGreenRunRecordsHonestNAndWritesNoRow` (PR files read
  via fake `gh` returns a source file, not a test file).
- `--author nobody` (unconfigured name) runs the sync, refuses the award on
  stderr, records nothing — covered by
  `testLedgerCISyncUnknownAuthorRefusesTheAwardAndWritesNoRow`.
- Running ci-sync twice (or re-syncing the same work item) appends no duplicate
  row — covered by `testLedgerCISyncSecondSyncAgainstTheLedgerAppendsNoRow`.
- `tob ledger ci-sync` with no usable `gh` is an honest n/a, no award — covered by
  the pre-existing `testLedgerCISyncWithoutGhIsHonestNAndWritesNoAward`.

## Environment notes

- The fake `gh` used by the ci-sync tests is installed on `PATH` for the test and
  cleaned up by the test; the fake answers `run` / `api` / `pr` and is the only
  `gh` the tests exercise.