## Modified

### REQUIREMENT REQ-dashboard-2

**The dashboard SHALL render a "Daemon runs" card from the daemon's bounded run
history** (the `DaemonState.history` PR #120 added): one row per run with the job
name (HTML-escaped), the outcome as a chip (icon + label, never color alone — an
`error` run is a crit `✕ error` chip, an `interrupted` run a warn `▲ interrupted`
chip, never a muted circle), and the run's real finish time in local time,
newest first. The card shows at most the 8 newest runs and is absent when the
daemon has no history. The collector reads `daemon-state.json` leniently: a
missing or pre-history state file is no runs, never an error. (Known limit: the
collector reads the default state directory; a configured `[daemon]
state_directory` is not consulted — record it in the spec, not silently.)

Acceptance Criteria:
- A snapshot with runs renders the "Daemon runs" card; job, outcome chip, real
  finish time; newest first (pinned by position in the rendered HTML).
- No runs renders no card; job names are escaped.
- The collector reads a pre-history state file AND a missing file as no runs.
- `chip("error")` is `✕ error` (crit) and `chip("interrupted")` is
  `▲ interrupted` (warn), pinned beside `testRendererPiecesNeverRelyOnColorAlone`.

