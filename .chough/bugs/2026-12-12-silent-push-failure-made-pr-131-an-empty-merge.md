---
kind: bug
id: 2026-12-12-silent-push-failure-made-pr-131-an-empty-merge
aliases: []
title: Silent push failure made PR 131 an empty merge
status: open
classification: environment
scope: in-scope
impact: Not yet assessed.
criteria: []
requirements: []
cases: []
evidence: []
receipts: []
environment: local clone tmp-q17-dash 2026-12-11
revision: 9e24e7f3feb33650579f6e5b15d92e1b4d0dae74
found_by: unknown agent (hc t1t7) (manual report)
session: 2026-12-12-2026-12-12-tob19-cli-selfupdate
actor:
  - terminal: t1t7
related: []
created: 2026-12-12T00:57:50Z
updated: 2026-12-12T15:13:13Z
---
# Silent push failure made PR 131 an empty merge

**What happened:** PR 131 merged with 0 changed files; the deployed binary lacked the feature

Actual: Push failed silently; PR diff empty; CI passed trivially; merge was a no-op

**Steps:** Trigger: git push -q github branch in a clone whose remotes were origin-only with stderr piped; the GitHub branch held only an empty commit

**Expected:** Push verified via ls-remote sha match and PR files count greater than zero before merge

**Why it matters:** Not yet assessed.

**Fix:** Not fixed yet.

## Log

- 2026-12-12T00:57:50Z · Reported (manual report) · by unknown agent (hc t1t7)
- 2026-12-12T15:13:13Z · Orchestrator triage (pi, 2026-12-12): the guard (ls-remote sha match + PR files > 0 before merge) belongs in Chough's ship/lifecycle path or a tob helper command, not in already-merged tob code. No tob product change can retroactively have caught it; the failure was an agent-run git push with stderr piped. Deferred pending a decision on where the guard lives (chough lifecycle vs a tob ship command). Incident itself already corrected: the feature shipped in a later PR. · by unknown agent (hc t1t7)
