# Testing

- Full suite green (DashboardTests 17/0/1 skipped after edits); lint clean.
- Pins: `✕ error` literal in the page render; `chip("error")`/`chip("interrupted")`
  beside `testRendererPiecesNeverRelyOnColorAlone`; newest-first by position;
  missing state file → no runs.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-dashboard-2 | Full suite green after fixes; DashboardTests pins the crit error chip, the interrupted chip, newest-first HTML position, the missing-file decode, and the escape; lint clean. |
