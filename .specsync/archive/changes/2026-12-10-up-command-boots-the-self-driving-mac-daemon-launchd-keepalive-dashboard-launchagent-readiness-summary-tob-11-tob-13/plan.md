---
change: up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13
artifact: plan
---

# Plan

## Approach

1. New `UpCommand` in Sources/tob/Commands/ (one command, TOB-8).
2. Reuse the dashboard install path (DashboardDefaults.plist) for the
   dashboard agent; add a DaemonDefaults LaunchAgent (KeepAlive=true,
   RunAtLoad=true) writing ~/Library/LaunchAgents.
3. Readiness: daemon lock/PID check, launchctl list probes, dashboard URL.
4. Tests: handler-level (TOB-9) with a sandboxed LaunchAgent dir override;
   pin idempotence, output shape, non-zero on failure.

## Out of scope

- The control-plane drafts TOB-12 (concurrency cap) and TOB-13 work-queue
  draining: separate changes; `tob up` only boots what exists today.
- Multi-machine orchestration.

## Steps

1. Implement; 2. full suite + lint; 3. live dogfood on this Mac; 4. Leif
gate; 5. ship.

## Constraints consulted

- HI criteria TOB-4 (never prints a secret), TOB-6 (plain non-zero
  failures), TOB-8 (one command per job), TOB-9 (real-behaviour tests).
- The interview record (quest q-2, 2026-12-10): Q3 self-driving Mac end
  state, Q10 `tob up` picked as the next build.
- Existing shipped machinery reused, not duplicated: the dashboard
  LaunchAgent installer (DashboardDefaults) and the daemon lock (Daemon.swift).

## Risks

- launchd domain quirks on the runner: tests use injected dirs, live
  dogfood verifies the real domain.
