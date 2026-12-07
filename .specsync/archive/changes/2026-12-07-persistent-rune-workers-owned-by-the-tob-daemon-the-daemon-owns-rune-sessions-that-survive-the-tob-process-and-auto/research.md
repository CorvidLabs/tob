---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: research
---

# Research

- The gap: `RuneHarness` (Sources/TobKit/RuneHarness.swift) resolves the
  template's runtime argv only; herdr's dispatch passes `[template, task]` to
  hc, and hc prepends the template body from the installed templates home
  (`~/.config/herdr-core/templates/`; repo mirror `herdr-templates/` — the
  mirror is stale, bench checker round 2 measured 4,326 vs 3,787 chars).
- Daemon state: `DaemonRuneSessions` already serves the daemon-rune socket
  with read/stop; daemon jobs are hardcoded to HerdrHarness; `tob agent
  status` samples `hc ls` only and cannot see rune sessions.
- Rate source: `PiSessionUsageSampler` (Sources/TobKit/PiSessionUsage.swift)
  exists with 7 tests and no production call site yet — this change adds them.