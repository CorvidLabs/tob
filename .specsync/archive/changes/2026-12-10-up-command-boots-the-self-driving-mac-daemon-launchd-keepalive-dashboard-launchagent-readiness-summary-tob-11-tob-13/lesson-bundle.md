# Lesson bundle: up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Up-command-boots-the-self-driving-mac-daemon-launchd-keepalive-dashboard-launchagent-readiness-summary-tob-11-tob-13
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/tob/Commands/Daemon.swift,specs/core/requirements.md
- **Acceptance**: Running tob up twice leaves one daemon, one dashboard agent, no duplicates; the readiness summary names daemon/dashboard/seats/jobs and exits non-zero naming failures

## Evidence

- Verification commit: `d6a77ff9f3501cbc39e421384ff0636dd2fa7a75`
- Base commit: `54cdefb6d297f5a9a995a3b51145f36d3074e442`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Leif's interview (quest q-2, 2026-12-10) set the bet: tob is the Mac's
agent rails and the end state is a self-driving Mac where Leif only answers
gates. Q10 picked `tob up` as the next build. The facts roll-up (first
daemon lane run) proved the need: the daemon had no keepalive, so blank days
recur (its flag 2). TOB-11/TOB-13 are the human-intent criteria this serves.

## From the change's testing.md

# Testing

Planned verification, recorded before implementation as this change's test
contract; the raw evidence rows below are appended at T2 with the real
summary line and commit SHA.

- Handler-level tests (TOB-9) in a new Tests/TobKitTests/UpCommandTests.swift
  with an injected LaunchAgents directory: idempotence (second run = no
  duplicate plist, no second daemon spawn), readiness output names
  daemon/dashboard/seats/jobs, failure paths exit non-zero with a plain
  message (TOB-6).
- Full suite must stay green: swift test, all tests, 0 failures.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-60 | To be recorded at implementation: the suite line plus the live dogfood receipt (tob up run twice on this Mac) appended here. |

## Live dogfood (2026-12-10, this Mac — recorded at 308bba6b851d461da48cc03817e154064f081a37)

- Run 1 (debug binary): killed the nohup daemon first; `tob up` installed
  the daemon keepalive agent + dashboard agent, daemon took the lock.
- Run 2: FOUND bootstrap race — dashboard re-bootstrap failed transiently
  (previous instance still reaping) and the summary probed the daemon before
  the spawn acquired the lock.
- Hardened (commit 308bba6b): bootstrap retry (3 attempts, 1 s backoff) for
  both agents; readiness polls the lock up to 6 s after a boot; the agent
  pins ~/.local/bin/tob (stable), not a debug checkout build (run 1 had
  pinned .build/debug/tob — fixed).
- Runs 3-5 after hardening: all green and idempotent; plist ProgramArguments
  = [/Users/tob/.local/bin/tob, daemon, run]; launchd daemon PID live with
  KeepAlive; `tob up status` correct.
- Suite 662/0/1 at 308bba6b851d461da48cc03817e154064f081a37; lint clean.

## Where these lessons go

- `specs/core/context.md`
