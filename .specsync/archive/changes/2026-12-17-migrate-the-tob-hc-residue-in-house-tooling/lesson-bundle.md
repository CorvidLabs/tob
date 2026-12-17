# Lesson bundle: migrate-the-tob-hc-residue-in-house-tooling

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Migrate the tob hc residue in house tooling
- **Kind**: Feature
- **Specs**: core
- **Paths**: scripts/live-suite.sh, fledge.toml, Tests/TobKitTests/LiveSuiteSmokeTests.swift
- **Acceptance**: scripts/live-suite.sh counts run-tagged sessions via 'tob agents --json' (jq over the agents array) and never calls the retired 'tob hc' passthrough; the fledge.toml [tasks.hc] lane is deleted; the live-suite smoke tests pass (new: the suite's args never carry 'hc -- ls' and always carry 'agents --json'; the count expression counts the agents shape and returns 0 for the legacy terminals shape), the full swift test suite is green, and fledge run lint exits 0

## Evidence

- Verification commit: `9aebefeab35aa0969c0f9489e49743c7a18aeb15`
- Base commit: `8cc42d0416e1e3145e6a708632fd94055bb8d882`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Follow-through on TOB-15 (q-14-3), whose scope Leif approved on 2026-12-17 in
the pi chat structured interview (relayed by the orchestrator): "Approve +
include residue; migrate both (live-suite.sh lines to tob agents --json,
retire the fledge.toml [tasks.hc] lane)". The q-14-1 inventory step 8 deferred
these two live citations to a separate task; this change is that task.

The retirement itself shipped at the head of this branch (`feat/tob-retire-hc-passthrough`):
`struct Hc` is gone from `Sources/tob/Commands/Harness.swift`, `tob hc <anything>`
is refused with one plain line, and the native verbs (`tob agent`, `tob task`,
`tob harness run`, `tob agents`) cover the seat loop. But two house-tooling
citations of the retired passthrough were left behind:

- `scripts/live-suite.sh` (lines 148 and 238) counted the run's tagged
  herdr sessions through `tob hc -- ls --json | jq ...` — that call now exits
  1 with the refusal line, so the herdr leg of the live suite is broken.
- `fledge.toml` carries a `[tasks.hc]` lane (`cmd = "~/.local/bin/tob hc $@"`)
  that wraps the retired passthrough.

The replacement for the count is `tob agents --json` (native since q-14-2,
REQ-core-63/64): one sorted-key object with an `agents` array of live sessions
(`address`, `finished`, `name`, `source`, `state`); finished terminals only
with `--all`. The herdr leg's before/after count keeps the same semantics —
count of live sessions whose name starts with the run's session-tag prefix.

## From the change's testing.md

# Testing

Method: the real `scripts/live-suite.sh` runs the way it is really called,
with the real `tob` binary faked only at the executable boundary (a bash
stand-in that records its argv and answers canned outcomes — the
`LiveSuiteSmokeTests` pattern, TOB-9). No mock servers, no RPC. The jq
expression under test is extracted from the suite script itself (the first
`jq -r --arg p "$LIVE_SESSION_TAG_PREFIX" '…'` occurrence) and run against
the real `jq` with the new and the legacy input shapes.

Coverage:

- `Tests/TobKitTests/LiveSuiteSmokeTests.swift` — new
  `testLiveSuiteCountsSessionsViaAgentsJsonNotHcPassthrough`: runs the full
  suite and asserts the recorded `tob` argv carries `agents --json` and never
  carries `hc -- ls` (fails before the change: the old script calls the
  retired passthrough, which the fake — mirroring the real retired binary —
  no longer answers).
- `Tests/TobKitTests/LiveSuiteSmokeTests.swift` — new
  `testSessionCountExpressionCountsTheAgentsShapeAndToleratesTheLegacyTerminalsShape`:
  the suite's embedded jq expression counts exactly the run-tagged session in
  the real `tob agents --json` shape (1) and returns 0 (not an error) for the
  legacy `hc ls --json` terminals shape (old input keeps working).
- Updated fixture: the fake `tob`'s `agents` case returns
  `{"agents":[]}`, the real shape in the empty state; the old `hc` case is
  dropped so the fixture mirrors the retired binary.
- Existing live-suite tests (all steps, rune leg, failing step, sentinels)
  pass unchanged against the new fixture.
- Manual verification of the real path (read-only):
  `.build/debug/tob agents --json | jq -r --arg p <prefix> '[.agents[]? |
  select((.name // "") | startswith($p)) | .address] | length'` returns 0
  for an untagged prefix and 1 for a prefix matching a live session.
- Full suite: `swift test` — 0 failures, exit 0; `swift build` exit 0;
  `fledge run lint` exit 0 ("lint: clean — every file under 800 lines, every
  function at complexity 15 or under").

## Where these lessons go

- `specs/core/context.md`
