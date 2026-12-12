---
change: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
artifact: tasks
---

# Tasks

All implementation tasks are complete (committed f7efb459..15f6a5ef):

- [x] Parallelize the five `omlx status` gathers (`async let`) — commit series #2.
- [x] Replace `brew services list` with `launchctl print` on macOS (−700ms) — #3.
- [x] Lazy memoized keychain + single-session warm-up — #5.
- [x] Minimal URLSessionConfiguration (no cache/cookies) — #6.
- [x] Raw POSIX-socket HTTP GET for plain http + batched cache-dir prefetch — #7.
- [x] Hardening: EINTR retries, honest throws — #10.
- [x] RawHTTPTests (11) + slimmed checks.sh with 45s settle — #18.
- [x] Settlement: criterion TOB-23 captured; this change created; deltas + artifacts
      written; files mapped into specs/core/core.spec.md.

Remaining (this change's own lifecycle):

- [x] Full-suite verification run (788 tests, 0 failures) + AC5 evidence bound: the recorded quiet-window anchor runs (log #20 47.8ms, #21 48.2ms); this session's three re-runs were busy-window artifacts (load 13-19) and are recorded as discards in testing.md.
- [x] `specsync change check --commit` run this session (verification recorded); scoped review and ship/archive follow at the accept gate.