# Plan

## Approach

Follow the page's existing card pattern: a snapshot field
(`daemonRuns: [DashboardDaemonRun]`), a lenient collector reading
`daemon-state.json`, and a renderer card with the existing `chip()` helper.
No new module; the state shape comes from PR #120 unchanged.

## Out of scope

- The `interrupted` marker's presence in history (deliberate omission in #120).
- Any daemon behavior change.

## Steps

1. `DashboardDaemonRun` + snapshot field.
2. Lenient collector `DashboardCollector.daemonRuns(stateDirectory:)`.
3. Renderer card gated on non-empty runs, `esc()` on all dynamic text, `chip()`
   for outcomes.
4. Pins: panel renders job/outcome/local time; absent when empty; escape;
   lenient collector (pre-history file = no runs).

## Risks

- The collector reads one small JSON file per page refresh; bounded by the
  50-record cap.

## Constraints Consulted

- specs/dashboard/requirements.md: icon + label never color alone;
  `DashboardRenderer.esc` on all dynamic text.
- TOB-9: pins prove real behavior (escape pin, lenient-decode pin).

## Verification

- Full suite green; live render of the real page at
  `~/local-ai-bakeoff/dashboard/index.html`.

## Artifacts

- plan.md, tasks.md, testing.md, docs.md, deltas/dashboard.md
