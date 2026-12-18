---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: testing
---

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
