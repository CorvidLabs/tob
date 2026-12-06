---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: testing
---

# Testing

- Unit: DaemonScheduler due/missed-run decisions across clock boundaries;
  DaemonLock acquire/refresh/reclaim; log hygiene (sanitize bounds detail to
  200 chars, single line, state-file-only).
- Cases: .chough/cases/daemon.jobs.cases.toml — five cases, 19 bound test
  names, each command run for real at HEAD: missed-slot 5/0, seat-refusal 2/0,
  lock-refusal 4/0, log-hygiene 4/0, config-refusal 4/0 (all exit 0).
- Handler: tob daemon --once and status through the real command entry with a
  temporary config — missing config exits 1 with one plain message (verified
  by hand on the real binary); the pinned handler test rides with the shipped
  suite (TOB-9).
- Full suite at HEAD: 545 tests (with the real-path handler test), 1 skipped (OnboardLive environmental), 0
  failures; DaemonTests green (now 28 with the override-resolves test). Lint clean. chough cases check green on the archived change.
- Commands: swift build, swift test, python3 tools/lint_limits.py.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-daemon-1 | DaemonTests runner end-to-end against a stub harness: due job spawns through the harness trait, waits, appends one log line (DaemonTests suite green at HEAD); seat-refusal case proves no spawn on refusal | pass |
| REQ-daemon-2 | config-refusal case 4/0: unknown seat / malformed schedule refuses before any spawn with the job named | pass |
| REQ-daemon-3 | lock-refusal case 4/0: second concurrent start refuses; stale lock reclaims after 24h | pass |
| REQ-daemon-4 | real-path handler test (testRealCommandOnceStatusAndMissingConfig): --once evaluates and exits, status prints jobs without spawning; hand-verified on the real binary | pass |
| REQ-daemon-5 | missed-slot case 5/0: job whose time passed while stopped runs exactly once on next start | pass |
| REQ-daemon-6 | log-hygiene case 4/0: sanitize bounds to 200 chars, single line, no task text or seat output | pass |
| REQ-daemon-7 | full suite green at HEAD (545/1/0 with the handler test); runner end-to-end with a stub harness + real command handler with a temporary config | pass |
