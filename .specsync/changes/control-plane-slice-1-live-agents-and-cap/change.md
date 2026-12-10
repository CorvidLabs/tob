---
id: control-plane-slice-1-live-agents-and-cap
state: verifying
type: feature
base_commit: 033b6416bbe9788a8aa9e26746ae090d6a5e572e
---

# Control-plane-slice-1-live-agents-and-cap

## Intent

control-plane-slice-1-live-agents-and-cap

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob agents lists live agents from daemon rune sessions (status op) and herdr terminals (hc ls), each source degrading independently and honestly; the [agents] max_live cap is read from the tob config (unset = no cap, garbage refused); the report names the cap and headroom; tob harness run refuses at the cap with a plain message naming cap, count and holders; the agents command is pinned on the registered surface

## No-spec Rationale

Not applicable
