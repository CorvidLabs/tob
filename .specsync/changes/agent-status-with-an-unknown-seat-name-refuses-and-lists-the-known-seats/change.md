---
id: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
state: verifying
type: bug_fix
base_commit: 67980dc613141ada9e8a06fc3ce9b966b3ceaa33
---

# Agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats

## Intent

agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats

## Affected Canonical Specs

- None

## Acceptance Criteria

- tob agent nosuchseat status exits 1 with a message naming 'nosuchseat' and listing the known seats; tob agent status (roster) and tob agent <known-seat> status are unchanged

## No-spec Rationale

TOB-6 (every failure exits non-zero with a plain message that says what to do next) already governs the behavior; this aligns the agent command with the existing criterion — no spec text changes
