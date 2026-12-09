---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: testing
---

# Testing

- Fake-hc tests: blocked launch exits 9 with the cwd named; herdr delivery
  order is body-then-task.
- Full swift test suite green; lint clean.
- Real-path check: a fresh clone under /tmp launches through tob harness run
  and the worker's first turn contains the task.

## Verification evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) in this checkout, branch
  `party-harness-driving`, with this change's implementation applied
  (trust-blocked fake-hc mode + blocked-outcome surfacing + delivery-order
  pin).
- Raw summary line: `Executed 595 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 121.207 (121.251) seconds`
- Exit code: 0
- Commit SHA at recording: `1da99cafa2d40f1a3bd177ddc8a7c8553497e9b3`
- The 1 skip is the designed live-onboard permission gate (pre-existing
  machine state).
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).
- Targeted: `swift test --filter HarnessFakeHcTests` → 12 tests, 0 failures
  (supporting observation, not the suite-level gate).
