---
change: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
artifact: testing
---

# Testing

- Unit tests: AgentUnknownSeatTests (3) — unknown seat names itself + lists
  known seats; verbs and bare form render; known seat does not refuse.
- Live real-path check: `tob agent flint` → exit 1, refusal names flint and
  the 7 known seats; `tob agent list` → exit 1; `tob agent qwen4 status` →
  exit 0; `tob agent status` roster unchanged.
- Full swift test suite green; lint clean.

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 653 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 125.529 (125.581) seconds`
- Exit code: 0
- Commit SHA at recording: `67980dc613141ada9e8a06fc3ce9b966b3ceaa33`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).
