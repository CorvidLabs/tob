---
id: control-plane-cap-fails-closed-command-path-pin
state: verifying
type: feature
base_commit: d9b4e62af451ad2a301850ea7d5e9828cdf57737
---

# Control-plane-cap-fails-closed-command-path-pin

## Intent

control-plane-cap-fails-closed-command-path-pin

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- With a cap set, an unavailable source makes the live count UNKNOWN and tob harness run refuses fail-closed naming the cap and each dead source; the refusal is pinned at the real command level (binary exits 1, no writer-guard record claimed); quoted max_live accepted; REQ-core-62 citations correct; dead code removed

## No-spec Rationale

Not applicable
