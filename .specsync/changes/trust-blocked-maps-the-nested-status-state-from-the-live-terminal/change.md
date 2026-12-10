---
id: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
state: verifying
type: bug_fix
base_commit: 54cdefb6d297f5a9a995a3b51145f36d3074e442
---

# Trust-blocked-maps-the-nested-status-state-from-the-live-terminal

## Intent

trust-blocked-maps-the-nested-status-state-from-the-live-terminal

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- The live capture (state live + status.state blocked + sent:false) settles .blocked with exit 9; a refusal with no blocked shape anywhere stays an error (exit 1); both pinned by tests replaying the exact captured JSON

## No-spec Rationale

Grok round-4 MAJOR B: the live trust-blocked terminal is state=live + status.state=blocked + sent:false; launchPlan maps it to .error/exit 1 — map it to .blocked/exit 9
