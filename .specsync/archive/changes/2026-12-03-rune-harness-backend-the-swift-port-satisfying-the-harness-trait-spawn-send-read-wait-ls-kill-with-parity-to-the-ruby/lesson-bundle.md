# Lesson bundle: rune-harness-backend-the-swift-port-satisfying-the-harness-trait-spawn-send-read-wait-ls-kill-with-parity-to-the-ruby

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Rune harness backend the swift port satisfying the harness trait spawn send read wait ls kill with parity to the ruby source
- **Kind**: Feature
- **Specs**: core
- **Paths**: specs/core/core.spec.md, Sources/TobKit/AgentCommandHarness.swift, Sources/TobKit/RuneHarness.swift, Sources/TobKit/RunePTY.swift, Sources/TobKit/RuneResult.swift, Sources/TobKit/RuneParsers.swift, Sources/TobKit/RuneSession.swift, Tests/TobKitTests/RuneHarnessTests.swift, Tests/TobKitTests/RunePTYTests.swift, Tests/TobKitTests/RuneParsersTests.swift, Tests/TobKitTests/RuneSessionTests.swift
- **Acceptance**: A RuneHarness type satisfies the Harness trait used by HerdrHarness: spawn (run-tagged names honored), send, read (bounded transcript), wait (advance-turn re-observe like the unfreeze fix), ls, kill and stop behave with parity to the Ruby rune source per the DESIGN-rune-swift-port checklist; tob agent <name> status reports a seat with no herdr through the rune backend honestly; the live-suite proves the backend when configured; the suite stays green.

## Evidence

- Verification commit: `5db085dd7d8931966e80793a08b83d1c49c862a7`
- Base commit: `f06f282cb0d30228e49acb7c8030444e6293677a`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

The 9/10 plan item 2 (Leif, 2026-11-29): rune backend, default when Herdr is
absent. The design was approved 2026-11-24 (quest q-13-1, tob issue #35);
this change implements it. Ruby source of truth:
`~/Development/CorvidLabs/work/rune-swift-design`.

## From the change's design.md

# Design

Realizes the approved `docs/DESIGN-rune-swift-port.md` (council delta round 9
pass; Leif approved 2026-11-24). RuneKit mirrors the HLD module table;
in-scope: pty_runner, session, parsers, result. RuneHarness adapts the port
to the Harness trait in DESIGN-harness-layer.md. cli/watch stay Ruby-only.

## From the change's testing.md

# Testing

(completed by the assigned worker)

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-42 | swift test 458/0 on 0.4.1 (RunePTYTests, RuneParsersTests, RuneSessionTests, RuneHarnessTests — real-PTY children end-to-end incl. reply/late-echo/no-echo/large-turn, cwd marker-file, witnessed-completion refusal). Reviewed: astra + fable verdict READY across three rounds (their cwd finding fixed in 606e6a1). |

## Where these lessons go

- `specs/core/context.md`
