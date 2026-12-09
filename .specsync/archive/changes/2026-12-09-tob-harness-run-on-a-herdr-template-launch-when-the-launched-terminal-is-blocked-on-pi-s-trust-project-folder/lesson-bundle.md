# Lesson bundle: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob harness run on a herdr template launch: when the launched terminal is blocked on pi's Trust-project-folder permission dialog the run must fail fast with an honest message naming the cwd (instead of leaving the seat blocked with the task undelivered), and the task must be delivered as the first user message once the dialog is answered — live-found on the bench-kit worker dispatch (t1r9, Qwen3-Coder-Next-80B): the worker answered the trust dialog itself and never received the task
- **Kind**: Operations
- **Specs**: core
- **Paths**: Sources/TobKit/HerdrHarness.swift, Sources/TobKit/AgentCommandHarness.swift, Tests/TobKitTests/HerdrHarnessTests.swift, Tests/TobKitTests/HarnessFakeHcTests.swift
- **Acceptance**: 1) When a herdr template launch's terminal is blocked on the trust dialog, tob harness run exits non-zero fast (within the wait budget) with a message naming the seat, the session id and the cwd to trust — the seat is not left silently blocked with the task undelivered. 2) The task text is delivered to the worker as its first user turn after the dialog is answered (pinned by a fake-client test asserting body/task ordering on the herdr path). 3) No change to the rune path or to hc itself. 4) Full swift test suite green; lint clean; real tob.toml md5 unchanged.

## Evidence

- Verification commit: `f86dcb0062f974f7c5bd0e5c0287ae77aaa4c32e`
- Base commit: `2cafe1bf7e8f7f62b730728bee1706a567bca0e5`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Live-found 2026-12-07 dispatching the bench-kit worker (t1r9,
qwen-coder-worker, Qwen3-Coder-Next-80B, fresh clone at
/private/tmp/tob-benchkit/clone): pi showed its Trust-project-folder dialog,
the terminal went blocked (permission), and the worker spent its first turn
answering the dialog itself - the task text never arrived. The harness left
the seat blocked with no honest failure. Leif approved the fix ("Yes").

## From the change's design.md

# Design

- Blocked-on-trust is an honest outcome, not an error to retry: the harness
  reports .blocked with the cwd named, exits 9, and the caller (orchestrator)
  either pre-trusts the cwd or re-dispatches. No dialog auto-answering: the
  trust decision is a human/security boundary, and answering it in code would
  grant code-execution permissions silently.
- Delivery pin: the herdr fake-client test asserts the launch payload is
  [template-body, task] like the rune pin, so a dialog-swallowed task can
  never pass silently again.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
