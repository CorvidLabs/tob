---
change: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
artifact: context
---

# Context

Grok dogfood round 4 (2026-12-10, read-only re-test of the merged YAML-real
guard) returned NOT CLEAN. MAJOR A: the guard skipped ALL uses: jobs, so a
job whose callee is a remote reusable workflow (owner/repo/path@ref) — a
file outside the scanned tree — left the guard at exit 0 while a self-hosted
job could hide in that remote callee. Round-3 shapes all confirmed fixed.
