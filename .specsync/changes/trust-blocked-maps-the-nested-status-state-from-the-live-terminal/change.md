---
id: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
state: draft
type: bug_fix
base_commit: 54cdefb6d297f5a9a995a3b51145f36d3074e442
---

# Trust-blocked-maps-the-nested-status-state-from-the-live-terminal

## Intent

trust-blocked-maps-the-nested-status-state-from-the-live-terminal

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- <!-- TODO: add observable acceptance criteria -->

## No-spec Rationale

Grok round-4 MAJOR B: the live trust-blocked terminal is state=live + status.state=blocked + sent:false; launchPlan maps it to .error/exit 1 — map it to .blocked/exit 9
