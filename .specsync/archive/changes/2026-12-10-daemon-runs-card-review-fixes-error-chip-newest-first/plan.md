# Plan

## Approach

Extend the existing `chip` map; tighten the renderer pin to the literal crit
chip; pin order by HTML position; shrink REQ-dashboard-2 to the card; add the
missing-file collector pin.

## Out of scope

- Wiring a configured `state_directory` into the collector (recorded as a known
  limit in the spec; a later change can pass the loaded `DaemonConfig`).

## Steps

1. chip map: error/interrupted entries.
2. Pins: literal `✕ error`, `chip("interrupted")`, newest-first position, missing file.
3. REQ-dashboard-2 rewrite.
4. Full suite + lint.

## Risks

- None beyond the card itself.

## Constraints Consulted

- Icon + label never color alone (dashboard spec); TOB-9 real-behavior pins.
