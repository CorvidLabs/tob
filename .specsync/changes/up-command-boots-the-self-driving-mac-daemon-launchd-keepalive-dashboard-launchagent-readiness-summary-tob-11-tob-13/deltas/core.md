# Delta - core

## Added

### REQUIREMENT REQ-core-60

(NEW) `tob up` SHALL be the one-command boot for the self-driving Mac: it
SHALL start the resident daemon under a launchd keepalive (so a blank day
cannot recur — the daemon must survive reboot and crash), install or refresh
the dashboard LaunchAgent, and print a one-screen readiness summary naming
the daemon state, the dashboard URL, the live seats and the scheduled jobs.

Acceptance Criteria:

- `tob up` is idempotent: running it twice does not duplicate agents,
  LaunchAgents or daemon instances (the daemon lock still holds).
- The daemon runs under a LaunchAgent with KeepAlive, starting at login;
  `tob up` installs it when missing and reports already-installed when
  present.
- The dashboard LaunchAgent is installed or refreshed by `tob up`.
- The readiness summary exits 0 when everything is up and non-zero with a
  plain message (TOB-6) naming what failed to start.
- `tob up` never prints a secret (TOB-4).
- The command is one tob command per TOB-8; a test exercises the real
  handler (TOB-9), pinning idempotence and the readiness output.