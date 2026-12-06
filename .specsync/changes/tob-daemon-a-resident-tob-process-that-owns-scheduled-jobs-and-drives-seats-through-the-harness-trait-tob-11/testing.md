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
- Full suite at HEAD: 544 tests, 1 skipped (OnboardLive environmental), 0
  failures; DaemonTests 26/26. Lint clean. chough cases check exits 1 only on
  REQ-daemon-5 being unmaterialized pre-approval (expected while draft).
- Commands: swift build, swift test, python3 tools/lint_limits.py.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-daemon-1 | DaemonTests lock/suite (26 tests, 0 failures at HEAD); chough cases lock-refusal 4/0 | pass |
| REQ-daemon-2 | DaemonTests scheduler due/missed across clock boundaries; missed-slot case 5/0 | pass |
| REQ-daemon-3 | DaemonTests log hygiene; log-hygiene case 4/0; sanitize bounds to 200 chars single-line | pass |
| REQ-daemon-4 | Hand-verified on the real binary: --once evaluates and exits, status prints jobs without spawning; config-refusal case 4/0; handler test through the real entry rides with the shipped suite | pass |
| REQ-daemon-5 | missed-slot catch-up case: Executed 5 tests, with 0 failures | pass |
| REQ-daemon-6 | seat-refusal case 2/0: unknown/incomplete seat refuses before spawn | pass |
| REQ-daemon-7 | swift build + swift test green at HEAD (544/1/0); handler test through the real command entry with a temporary config | pass |
