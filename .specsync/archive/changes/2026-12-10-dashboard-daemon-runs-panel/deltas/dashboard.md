## Added

### REQUIREMENT REQ-dashboard-2

The rendered `index.html` SHALL be a self-contained single-screen page (inline CSS + SVG,
no external assets) that:

- refreshes itself with `<meta http-equiv=refresh content=60>`;
- shows KPI cards: oMLX up/down + uptime, model memory used/max + models loaded,
  requests in flight + waiting, agents working + terminals open, output tokens today +
  requests, downloads % + GiB, the tracked task (or "add task.json"), and disk free + SSD
  cache;
- shows a "Daemon runs" card from the daemon's bounded run history (the
  `DaemonState.history` PR #120 added): one row per run with the job name
  (HTML-escaped), the outcome as a chip (icon + label, never color alone), and
  the run's real finish time in local time, newest first; the card is absent
  when the daemon has no history, and the collector reads `daemon-state.json`
  leniently (a missing or pre-history state file is no runs, never an error);
- draws the team/server node diagram (Leif → Claude → oMLX :8000 → the three team models
  → their agents; downloads; ComfyUI :8188 box);
- shows per-model bar charts (output tokens today, generation tok/s, top 5) and two
  sparklines (model memory, requests in flight) from the trimmed history;
- shows the downloads list with percent bars, the agent-task card (commits, uncommitted
  count, current step), the context-recall table (team models × window sizes, `✓`/`✕`
  with minutes to answer), the scorecard ratings as heat cells, the Now/Next/Done notes,
  and the GitHub card (PRs, CI runs, open issues);
- conveys every status with **icon + label, never color alone**;
- HTML-escapes all dynamic text (`DashboardRenderer.esc`).

Acceptance Criteria:
- The page starts `<!doctype html>` and contains the refresh meta tag (pinned by
  `testFullPageRendersFromAnEmptySnapshot`).
- A snapshot with daemon runs renders the "Daemon runs" card with job, outcome chip and
  real finish time; no runs renders no card; job names are escaped; the collector reads
  `daemon-state.json` leniently (pinned by the q-9 DashboardTests).
