# Lesson bundle: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/TobKit/HerdrHarness.swift, Tests/TobKitTests/HarnessFakeHcTests.swift, specs/core/requirements.md
- **Acceptance**: The live trust-dialog shape (hc run exits 0, sent:false, state blocked) surfaces as .blocked — tob harness run exits 9 with seat/session/cwd named; fake-hc test replays the live shape; delivery-order pin unchanged

## Evidence

- Verification commit: `6d61a41736cda59d2f6083450319c75451676b08`
- Base commit: `ac7b1346df8da1872f8567b97b741c5af8b0ad89`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Grok dogfood round 3 (release v0.6.0, report /tmp/grok-dogfood-3-report/REPORT.md,
MAJOR 2): a live herdr launch blocked on pi's Trust dialog exits 1, not 9, and
the message does not name the seat or the cwd. The live shape differs from the
shipped fake: `hc run` exits 0 with `first_message.sent: false` (hc refuses
to type into the dialog) while the terminal is already `blocked`;
`launchPlan` mapped that to `.error` → exit 1, and the exit-9 branch shipped
in the trust-dialog change was never reached. The shipped fake-hc test replayed
an invented `sent: true` + later blocked wait, so the pin did not cover the
live shape. Leif approved the fix order ("yes", pi chat 2026-12-09).

## From the change's testing.md

# Testing

- Fake-hc `trust-refused` mode replays the live shape; the trust-dialog pin
  asserts `.blocked` from it.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-54 | `swift test --filter HarnessFakeHcTests`: 12 tests, 0 failures — `testFakeHcTemplateLaunchBlockedOnTrustDialogSurfacesBlockedOutcome` spawns with the live payload (`sent: false`, `state: blocked`) and asserts `.blocked`; `testFakeHcTemplateLaunchDeliversBodyThenTask` pins body-then-task. The exit-9 mapping in `tob harness run`'s `.blocked` branch names the seat, session id and cwd (shipped in the trust-dialog change, now actually reachable). |

## Verification evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) on branch `trust-live-shape`.
- Raw summary line: `Executed 650 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 127.583 (127.626) seconds`
- Exit code: 0
- Commit SHA at recording: `ac7b1346df8da1872f8567b97b741c5af8b0ad89`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).

## Where these lessons go

- `specs/core/context.md`
