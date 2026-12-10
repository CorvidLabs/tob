---
change: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
artifact: plan
---

# Plan

## Approach

1. `launchPlan`: when `sent == false` and the run result's `state` is
   `blocked`, return `.blocked` (the refusal reason is hc refusing to type
   into the dialog — never an error to report as the conductor's outcome).
2. Fake-hc: a `trust-refused` mode whose run payload is the live shape;
   the trust-dialog test uses it.

## Out of scope

- MAJOR 1 (guard rewrite) and MAJOR 3 (docs sweep) — separately tasked.

## Steps

1. Edit + tests; full suite; check; review (ask Leif first); ship.

## Risks

- Other `sent: false` refusals (seat refused, hc error) keep their `.error`
  mapping — only the blocked-terminal state maps to `.blocked`.
