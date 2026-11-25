---
id: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
state: verifying
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# Tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer-design

## Intent

tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer-design

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob agent status renders one line per character (name, level, xp bar, party) computed from the real scorecard/session evidence; --panel <name> renders the full sheet (skills bars, stats with provenance, party, log) per the approved character-layer design section 5; --json for agents; ASCII fallback when the terminal is not UTF-8; recomputed from evidence with a stale-computed warning, never hand-accumulated; swift build and swift test all green with real-path tests over the real scorecard file

## No-spec Rationale

Not applicable
