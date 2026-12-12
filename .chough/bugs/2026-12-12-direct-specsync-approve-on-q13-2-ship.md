---
kind: bug
id: 2026-12-12-direct-specsync-approve-on-q13-2-ship
aliases: []
title: direct-specsync-approve-on-q13-2-ship
status: open
classification: unclassified
scope: in-scope
impact: Not yet assessed.
criteria: []
requirements: []
cases: []
evidence: []
receipts: []
environment: macOS orchestrator seat, GLM, session 2026-12-12-q18-party-card audit
revision: 2438b07eb08e9366bf5b6f5a34256f117884e545
found_by: unknown agent (hc t1t7) (manual report)
session: 2026-12-12-2026-12-12-q18-party-card
actor:
  - terminal: t1t7
related: []
created: 2026-12-12T03:05:11Z
updated: 2026-12-12T15:13:16Z
---
# direct-specsync-approve-on-q13-2-ship

**What happened:** During the q-13-2 ship (PR #132, 2026-12-12) the orchestrator ran 'specsync change approve ... --actor 0xLeif' directly on the change instead of using Chough's passthrough; surfaced by the q-13-4 checker's audit (session line 857, <redacted:system-path>).

Actual: specsync change approve was invoked directly; the approval itself was real (Leif's typed yes, session 01a26571) but the record path bypassed Chough's receipt mechanics.

**Steps:** Trigger: Time pressure during the #132 empty-merge correction; the chough passthrough path for ship decisions was skipped.

**Expected:** Every human decision recorded through Chough (gate record / checkpoint --close-gate / change ship with resolvable citation) — house rule since 2026-11-25.

**Why it matters:** Not yet assessed.

**Fix:** Not fixed yet.

## Log

- 2026-12-12T03:05:11Z · Reported (manual report) · by unknown agent (hc t1t7)
- 2026-12-12T15:13:16Z · Orchestrator triage (pi, 2026-12-12): the underlying approval was real (Leif's typed yes, session 01a26571) so no decision is void; the defect is the record path, which bypassed Chough's receipt mechanics. The house rule (every human decision through Chough) already exists. Closing the loop needs Leif's word on whether the q13-2 approval should be re-recorded through Chough's passthrough or the bug is closed as a logged process violation with the rule already in force — recorded here, not decided by an agent. · by unknown agent (hc t1t7)
