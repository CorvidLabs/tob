---
id: seats-harness
state: draft
type: feature
base_commit: 960c1022432b6da6a2100f9d6233e4ad3107ef09
---

# Seats-harness

## Intent

seats-harness

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- AC1-AC4 as written in change.md: no-hang hc read over 64KB, six-op Harness trait with herdr backend per the corrected hc 0.1.22 mapping, real-path tests (real hc session + 200KB streaming child), seat bindings resolved by explicit config only with plain non-zero refusals

## No-spec Rationale

Not applicable

## Record note (2026-11-25, orchestrator)

`affected_paths` above redacts two entries: the leak guard (#368) treats the machine's
Bonjour LocalHostName `Tob` as this machine's host name, so paths holding it
(`Sources/tob/Tob.swift`) refuse as `refused:leak`. Leif's ruling in chat (pi chat t14z,
2026-11-25): allow `tob` as a special case, but NOT in chough — handle it in this change
instead. The redacted entries really are:

- `Sources/tob/Tob.swift` (new harness/seat commands)
- `Tests/TobKitTests/` (streaming + harness real-path tests) — both test files listed plainly

`chough change ready` is clean. The substring collision is a known false-positive edge;
recorded here per option 1 (local handling, no code change).
