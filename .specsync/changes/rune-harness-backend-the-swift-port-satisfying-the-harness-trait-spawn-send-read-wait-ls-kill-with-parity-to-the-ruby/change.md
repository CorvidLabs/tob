---
id: rune-harness-backend-the-swift-port-satisfying-the-harness-trait-spawn-send-read-wait-ls-kill-with-parity-to-the-ruby
state: verifying
type: feature
base_commit: f06f282cb0d30228e49acb7c8030444e6293677a
---

# Rune harness backend the swift port satisfying the harness trait spawn send read wait ls kill with parity to the ruby source

## Intent

rune harness backend the swift port satisfying the harness trait spawn send read wait ls kill with parity to the ruby source

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- A RuneHarness type satisfies the Harness trait used by HerdrHarness: spawn (run-tagged names honored), send, read (bounded transcript), wait (advance-turn re-observe like the unfreeze fix), ls, kill and stop behave with parity to the Ruby rune source per the DESIGN-rune-swift-port checklist; tob agent <name> status reports a seat with no herdr through the rune backend honestly; the live-suite proves the backend when configured; the suite stays green.

## No-spec Rationale

Not applicable
