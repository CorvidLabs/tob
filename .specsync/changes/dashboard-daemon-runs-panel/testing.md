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
