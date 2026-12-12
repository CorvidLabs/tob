---
change: up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13
artifact: requirements
---

# Requirements

### REQ-core-60 — tob up boots the self-driving Mac

See deltas/core.md for the full text: idempotent boot of daemon
(launchd KeepAlive) + dashboard agent + readiness summary; plain-message
failures; never prints a secret.

Acceptance Criteria:

- Idempotent (second run changes nothing).
- Daemon LaunchAgent installed with KeepAlive, starts at login.
- Dashboard LaunchAgent installed/refreshed.
- Readiness summary exit 0 when up; non-zero naming failures (TOB-6).
