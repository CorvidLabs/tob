# Lesson bundle: dashboard-daemon-runs-panel

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Dashboard-daemon-runs-panel
- **Kind**: Feature
- **Specs**: dashboard
- **Paths**: Sources/TobKit/Dashboard.swift, Tests/TobKitTests/DashboardTests.swift
- **Acceptance**: The dashboard renders a Daemon runs panel from the daemon's bounded run history: job, outcome chip (icon + label), real finish time; no panel when no history; job names HTML-escaped; the collector reads daemon-state.json leniently (no history key = no runs, never corrupt)

## Evidence

- Verification commit: `b69d544d47711c0002b9b639ec15a2c029371ebc`
- Base commit: `a3c7a0eae6cf5a15e9dd6ddd61cacf5de598469c`
- Verified by: `specsync check --spec dashboard`

## From the change's context.md

# Context

Week plan Wed (quest q-9): the 2026-12-10 morning both scheduled jobs errored
(spawn-failed) while the daemon ran yesterday's binary — visible only via
`tob daemon status`. PR #120 gave the daemon a bounded run history; this
change surfaces it on the dashboard page so job failures are visible at a
glance. Worker bonsai was dispatched (q-9-1) but hit context limits mid-design;
the orchestrator completed the small panel.

## From the change's testing.md

# Testing

- Full suite: 692 tests, 1 skipped, 0 failures (689 before; DashboardTests +3).
- Pins: `testDaemonRunsPanelRendersJobOutcomeAndRealTime`,
  `testDaemonRunsPanelIsEmptyWithoutRunsAndEscapesJobNames`,
  `testDaemonRunsCollectorReadsTheStateFileLeniently` (pre-history file = no runs).
- Live: the real page renders (`tob dashboard run --once`); the card shows when
  the restarted daemon records its first run (state file gains `history` on the
  next tick).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-2 | Full suite: 692 tests, 1 skipped, 0 failures (DashboardTests +3). Pins: panel renders job/outcome chip/local finish time; absent when empty; job names escaped (`&lt;script&gt;`); collector lenient (pre-history state file = no runs). Live: `tob dashboard run --once` renders the page; the card appears once the restarted daemon records its first history entry. |

## Where these lessons go

- `specs/dashboard/context.md`
