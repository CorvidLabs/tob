# Lesson bundle: ci-sync-test-gated-author-and-cross-run-dedup

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Ci-sync test-gated author and cross-run dedup
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/<redacted:host-name>/<redacted:host-name>.swift, Tests/TobKitTests/TobCommandTests.swift, Sources/TobKit/EvidenceLedger.swift, changelog.d/2026-11-29-ci-sync-test-gated-author-and-cross-run-dedup.md, specs/core/history/ci-sync-test-gated-author-and-cross-run-dedup.md, specs/core/requirements.md
- **Acceptance**: Each XP source pays exactly once per (beneficiary, kind, work item); bare sub-done records 0 XP unwitnessed; self-review earns nothing; gh unavailable renders honest n/a; panel and ledger list distinguish witnessed/unwitnessed; ci-sync pays the authoring seat only for green runs whose delivered work added tests (no test additions = honest n/a line, no row); unknown --author runs the sync, refuses on stderr, records nothing; running ci-sync twice appends no duplicate row; suite green.

## Evidence

- Verification commit: `c932cee8d6ae30ec7491c639b8f08201c5c7aae8`
- Base commit: `f06f282cb0d30228e49acb7c8030444e6293677a`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

The corvid-agent review of PR #59 flagged two valid AC gaps (author paid
whatever the caller names, no test check; dedup only in-run so a second sync
re-appends). Leif directed the fan-out fix 2026-11-29. REQ-core-39's AC
("pay green runs with new tests") already promises this; the code
under-implemented it.

## From the change's design.md

# Design

No structural change: the checks live in `LedgerCISync.run()` beside the
existing gh read; the roster lookup reuses the one tob-owned seats config
read; dedup keys stay (beneficiary, kind, work item).

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
