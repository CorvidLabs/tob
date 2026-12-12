# Lesson bundle: daemon-runs-card-review-fixes-error-chip-newest-first

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Daemon-runs-card-review-fixes-error-chip-newest-first
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift, specs/dashboard/requirements.md
- **Acceptance**: An error run renders a crit x-error chip and an interrupted run a warn triangle-interrupted chip, never a muted circle; the card reads newest first (pinned by position); the 8-row cap is in the spec; the collector reads a missing state file as no runs; REQ-dashboard-2 covers only the Daemon runs card

## Evidence

- Verification commit: `e1390a89207f1d37bc361b2a5445d6254b11bf14`
- Base commit: `54be197f066da4cabc5635bb2287f8fb8b8944b0`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Round-1 review of PR #121 by corvid-agent (2026-12-10). The card exists so the
2026-12-10 morning spawn-failed blank is visible at a glance — a muted circle on
those rows would have read as "fine".

## From the change's testing.md

# Testing

- Full suite green (DashboardTests 17/0/1 skipped after edits); lint clean.
- Pins: `✕ error` literal in the page render; `chip("error")`/`chip("interrupted")`
  beside `testRendererPiecesNeverRelyOnColorAlone`; newest-first by position;
  missing state file → no runs.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-2 | Full suite green after fixes; DashboardTests pins the crit error chip, the interrupted chip, newest-first HTML position, the missing-file decode, and the escape; lint clean. |

## Where these lessons go

- `specs/dashboard/context.md`
