# Lesson bundle: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
- **Kind**: BugFix
- **Paths**: Sources/tob/Commands/Agent.swift,Tests/TobKitTests/AgentCommandHarnessTests.swift,specs/core/requirements.md
- **Acceptance**: tob agent nosuchseat status exits 1 with a message naming 'nosuchseat' and listing the known seats; tob agent status (roster) and tob agent <known-seat> status are unchanged

## Evidence

- Verification commit: `698512b342b1b9b609b7db32eed872c35f76633a`
- Base commit: `67980dc613141ada9e8a06fc3ce9b966b3ceaa33`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

# Context

Grok dogfood round 3 (v0.6.0 report, minor 2): `tob agent list` and
`tob agent flint` exit 0 and render the whole roster — an unknown or
typoed seat name is silently accepted. Leif picked this as the small
feature to build together through the full lifecycle (pi chat structured
interview, 2026-12-10). Behavior contract: TOB-6 (every failure exits
non-zero with a plain message that says what to do next). Verbs
(status/send/stop/do as the consumed token) must keep rendering the roster.

## From the change's testing.md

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

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
