# Plan

## Approach

`countKnown` gate before the at-cap check in HarnessRun; a
`capUnknownRefusal` message builder; subprocess-based command-path pin (real
binary, temp HOME config layout, capped, no hc on PATH, guarded checkout).

## Out of scope

- Filtering herdr rows to worker terminals (non-blocking reviewer note; a
  later slice).

## Steps

1. countKnown + capUnknownRefusal.
2. HarnessRun fail-closed guard.
3. Command-path subprocess pin + quoted-value pin.
4. Citation and dead-code cleanup.
5. Full suite + lint.

## Risks

- The subprocess pin is macOS-only (skips elsewhere) — the same shape the
  repo's other live-path pins use.

## Constraints Consulted

- TOB-6 plain refusals; TOB-9 real-path pins; REQ-core-44 surface reachability.

## Verification

- Full suite green; lint clean.
