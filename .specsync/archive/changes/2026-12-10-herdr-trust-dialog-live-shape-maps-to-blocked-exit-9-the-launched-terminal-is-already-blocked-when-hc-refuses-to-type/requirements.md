---
change: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
artifact: requirements
---

# Requirements

### REQ-core-54 — the live refusal shape surfaces as blocked

See deltas/core.md for the second clarification paragraph: `sent: false` +
terminal `blocked` SHALL surface as `.blocked` (exit 9), and the fake-client
test SHALL replay the live shape.

Acceptance Criteria:

- A fake-hc launch with `sent: false` + `state: blocked` yields the
  `.blocked` outcome (exit 9 path in `tob harness run`).
- The delivery-order pin (template body, then task) is unchanged.
