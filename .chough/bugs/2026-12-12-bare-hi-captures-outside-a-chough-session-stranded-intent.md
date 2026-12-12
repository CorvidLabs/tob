---
kind: bug
id: 2026-12-12-bare-hi-captures-outside-a-chough-session-stranded-intent
aliases: []
title: Bare hi captures outside a chough session stranded intent criteria on a diverged branch
status: open
classification: product-defect
scope: in-scope
impact: Not yet assessed.
criteria: []
requirements: []
cases: []
evidence: []
receipts: []
environment: local (pi chat 01a26571, 2026-12-11/12)
revision: 9e24e7f3feb33650579f6e5b15d92e1b4d0dae74
found_by: unknown agent (hc t1t7) (manual report)
session: 2026-12-12-2026-12-12-tob19-cli-selfupdate
actor:
  - terminal: t1t7
related: []
created: 2026-12-12T00:57:11Z
updated: 2026-12-12T15:13:13Z
---
# Bare hi captures outside a chough session stranded intent criteria on a diverged branch

**What happened:** Intent PR #133 was CONFLICTING against merged main and had to be closed and re-PR'd as #134; the TOB-16/TOB-17 criteria sat on a lineage no other agent could resume

Actual: Bare hi captures + stale lineage; #133 dead-ended

**Steps:** Trigger: TOB-16 and TOB-17 were captured with bare hi calls (no chough session), committed on local main ahead of github/main while #128 merged upstream

**Expected:** Intent capture runs inside a chough session (house rule 5); the intent branch is cut from a freshly fetched main

**Why it matters:** Not yet assessed.

**Fix:** Not fixed yet.

## Log

- 2026-12-12T00:57:11Z · Reported (manual report) · by unknown agent (hc t1t7)
- 2026-12-12T15:13:13Z · Orchestrator triage (pi, 2026-12-12): the stranded criteria (TOB-16/17) were already rescued — #133 closed, re-PR'd as #134 from fresh main and merged. The prevention rule (capture inside a chough session) already exists as house rule 5; a tool-side guard would live in hi or chough, not tob. Deferred: leaving open until a decision on an upstream guard, but no stranded intent remains. · by unknown agent (hc t1t7)
