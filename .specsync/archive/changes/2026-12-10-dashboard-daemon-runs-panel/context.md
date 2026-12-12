# Context

Week plan Wed (quest q-9): the 2026-12-10 morning both scheduled jobs errored
(spawn-failed) while the daemon ran yesterday's binary — visible only via
`tob daemon status`. PR #120 gave the daemon a bounded run history; this
change surfaces it on the dashboard page so job failures are visible at a
glance. Worker bonsai was dispatched (q-9-1) but hit context limits mid-design;
the orchestrator completed the small panel.
