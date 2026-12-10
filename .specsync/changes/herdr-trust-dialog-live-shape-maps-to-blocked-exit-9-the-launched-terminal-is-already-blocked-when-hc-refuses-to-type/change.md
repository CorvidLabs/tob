---
id: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
state: verifying
type: bug_fix
base_commit: ac7b1346df8da1872f8567b97b741c5af8b0ad89
---

# Herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type

## Intent

herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- The live trust-dialog shape (hc run exits 0, sent:false, state blocked) surfaces as .blocked — tob harness run exits 9 with seat/session/cwd named; fake-hc test replays the live shape; delivery-order pin unchanged

## No-spec Rationale

Grok dogfood round 3 MAJOR 2: the live trust-dialog shape (hc run exits 0 with first_message.sent:false and the terminal already blocked) mapped to .error/exit 1, never reaching the exit-9 branch; map it to .blocked and pin the live shape in the fake-hc test
