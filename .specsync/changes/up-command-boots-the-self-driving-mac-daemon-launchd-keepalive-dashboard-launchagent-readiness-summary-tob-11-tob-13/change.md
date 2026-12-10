---
id: up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13
state: verifying
type: feature
base_commit: 54cdefb6d297f5a9a995a3b51145f36d3074e442
---

# Up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13

## Intent

up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Running tob up twice leaves one daemon, one dashboard agent, no duplicates; the readiness summary names daemon/dashboard/seats/jobs and exits non-zero naming failures

## No-spec Rationale

tob up boots the self-driving Mac: daemon with launchd keepalive, dashboard agent, readiness summary (interview Q10, TOB-11/TOB-13)
