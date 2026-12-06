---
change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
artifact: testing
---

# Testing

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-53 | Bench executed 2026-12-06 with temporary seats files (`TOB_SEATS`), identical model/task/timeout, one seat at a time: herdr then rune, both done, both rows in docs/evidence/harness-bench-2026-12-06.md with session-owned rates (PiSessionUsageSampler over each run's own pi session JSONL, never the oMLX machine-wide counter) and no malformed tool calls. Rune had no per-session rate before the change, so the sampler was fixed first (Sources/TobKit/PiSessionUsage.swift + Tests/TobKitTests/PiSessionUsageTests.swift, 7 tests) and the report says so. The real seats config untouched (md5 e2ae4b3e2db5f0f852e3b78be945b294 before and after). The report ends the change: no default switch. |

- The sampler fix's unit tests pin the cwd-slug rule against pi's real session
  directories, compute the rate from session-owned counters only, keep a
  missing rate missing (nil, never a daily-average fill), pick the run's own
  newest record since the run start, and refuse a missing record.
- Two harness correctness fixes the bench forced carry their own tests:
  `HarnessFakeHcTests.testFakeHcWaitEndedByTheAgentMessageSettlesDone` (herdr
  message settle is done, not a timeout) and
  `RuneHarnessTests.testRealPtyAgentRuntimeLaunchWaitsForBootQuietBeforeDeliveringTheTask`
  (the rune launch task is delivered after boot quiet, real PTY).
- Full suite: `swift test` — 577 tests, 0 failures, 1 skipped (2026-12-06).
- `specsync check` exits 0 at ship.