# Lesson bundle: rune-backend-shalls-agent-verbs-default-timeout-kill

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Rune-backend-shalls-agent-verbs-default-timeout-kill
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/tob/Tob.swift, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/RuneHarness.swift, Sources/TobKit/RuneSession.swift, Tests/TobKitTests/RuneHarnessTests.swift, Tests/TobKitTests/RuneSessionTests.swift, herdr-templates/tob-live-smoke.md, README.md
- **Acceptance**: REQ-core-42 remaining SHALLs close: tob agent send/stop/status/do resolve through the rune backend when a seat binds rune or rune-shell; the rune backend is the default when no Herdr install is present (tob agent <name> status works, no hard failure); the rune wait honors --timeout (default 120s, never longer than requested); kill is idempotent (second kill on a reaped session is a no-op success); the live e2e suite has a rune leg (backend named by run configuration); README documents the rune backend. Full swift test green (458+new, 0 failures).

## Evidence

- Verification commit: `eb0b85a61db623bc098fcaff99996cd3481a9469`
- Base commit: `0832d05b81eb983dc2b1bcf8f3e94f3836cf57d6`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

PR #74 (the rune port, REQ-core-42) was reviewed by corvid-agent: the PTY,
parsers, session core, harness, witnessed completions and cwd honor are done
and green (458/0), but six SHALLs remain unwired: agent verbs still resolve
Herdr only, no rune default when Herdr is absent, --timeout ignored in the
rune wait (120s cap), kill not idempotent, no live-suite rune leg, README
silent. Leif chose 'Implement fully' (2026-12-03, chat). The requirement TEXT
does not change — this change implements what REQ-core-42 already says.

## From the change's design.md

# Design

- **Verb resolution**: the three `AgentCommandHarness.makeHarness` call sites
  in Tob.swift ask the seat's `harness` field first; a rune/rune-shell binding
  resolves `makeRuneHarness(for:)`. No seat-bound rune + Herdr absent → fall
  back to rune with a `/bin/sh -lc` session; both absent → the existing honest
  refusal, naming what is missing.
- **Timeout**: RuneHarness's wait takes a configurable seconds parameter
  (default 120, clamped to the requested value); the tob wait verb threads it.
- **Idempotent kill**: kill checks the child state first; a reaped session
  returns success (a no-op), never an error.
- **Live leg**: the live-smoke template reads TOB_LIVE_BACKEND and drives a
  rune-backed seat through the same flow when it names rune.
- **README**: a short section after the agent/herdr docs.

## From the change's testing.md

# Testing

- Full swift test green (458 + new, 0 failures).
- New tests: verb wiring, Herdr-absent default, timeout threading,
  idempotent kill.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-42 | swift test 476/0 (474 baseline + the new wiring/default/timeout/kill/template-runtime/council/read tests). LIVE-proven: `TOB_LIVE_BACKEND=rune bash scripts/live-suite.sh` → PASS cast/send/do-quest/poll/stop/status/ledger-verify (all 7, real oMLX path through the rune backend); the herdr leg also 7/7 (no regression). |

## Where these lessons go

- `specs/core/context.md`
