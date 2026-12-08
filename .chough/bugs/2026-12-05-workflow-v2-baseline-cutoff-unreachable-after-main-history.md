---
kind: bug
id: 2026-12-05-workflow-v2-baseline-cutoff-unreachable-after-main-history
aliases: []
title: workflow-v2 baseline cutoff unreachable after main history rewrite freezes change-ledger writes
status: verified
classification: unclassified
scope: in-scope
impact: "Full Chough lifecycle blocked: session cannot link the native change, affected_paths cannot be declared, check/approve/ship cannot run. The rewritten default branch affects every agent, not one checkout."
criteria: []
requirements: []
cases: []
evidence:
  - 2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/2026-12-08-baseline-cutoff-unreachable-failed
  - 2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/2026-12-08-baseline-bridged-lifecycle-passes
  - 2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/2026-12-08-baseline-bridged-vault-shipped
receipts: []
environment: macOS, chough 0.6.5, repo CorvidLabs/tob, branch daemon-tob-11 rebased on rewritten main
revision: 628cef480823cc4427b93ae8b3e06276bc16d029
found_by: unknown agent (hc t1ky) (manual report)
session: 2026-12-05-2026-12-05-resident-daemon
actor:
  - terminal: t1ky
related: []
created: 2026-12-05T20:28:59Z
updated: 2026-12-08T21:10:02Z
---
# workflow-v2 baseline cutoff unreachable after main history rewrite freezes change-ledger writes

**What happened:** Every write to the native change ledger fails: specsync change status exits 1 with 'workflow-v2 baseline cutoff must be an ancestor of its introduction's first parent'; chough change answer/check/approve refuse the same; chough checkpoint --native-change refuses as native-change-unknown. Only read-only chough change ready works.

Actual: The cutoff SHA is orphaned; the baseline file is immutable after introduction (editing it trades the ancestor error for 'baseline changed after its introduction'); specsync doctor does not report the condition; no repair command found (init --repair restores missing files only; migrate is schema-family only). Precedent: commit a5ac59d (2026-11-22, 'Merge the chough-adoption history ... so the workflow-v2 baseline cutoff is reachable from main') performed the same reachability repair by history merge.

**Steps:** Trigger: Default branch force-pushed (old tip orphaned, new tip has unrelated history) and a feature branch rebased onto the new tip; the SpecSync bootstrap/adoption commit recorded in .specsync/bootstrap.json, .specsync/adoption-report.json and .specsync/workflow-v2-baseline.json is no longer an ancestor of anything on the new history.

**Expected:** Either the ledger stays readable/writable across a history rewrite (or a supported re-baseline path exists), or the rewrite carries the baseline pointer with it.

**Why it matters:** Full Chough lifecycle blocked: session cannot link the native change, affected_paths cannot be declared, check/approve/ship cannot run. The rewritten default branch affects every agent, not one checkout.

**Fix:** specsync change re-baseline (spec-sync 2026-12-08 build) plus the hash-chained ledger entry in .specsync/rebaseline-ledger.jsonl; the strict walk is unchanged for repositories without a rewrite.

## Log

- 2026-12-05T20:28:59Z · Reported (manual report) · by unknown agent (hc t1ky)
- 2026-12-08T21:09:47Z · evidence: [2026-12-08-baseline-cutoff-unreachable-failed](../sessions/2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/evidence/2026-12-08-baseline-cutoff-unreachable-failed.md) · by unknown agent (hc t14z)
- 2026-12-08T21:09:47Z · evidence: [2026-12-08-baseline-bridged-lifecycle-passes](../sessions/2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/evidence/2026-12-08-baseline-bridged-lifecycle-passes.md) · by unknown agent (hc t14z)
- 2026-12-08T21:10:02Z · evidence: [2026-12-08-baseline-bridged-vault-shipped](../sessions/2026-12-08-fix-vault-case-cargo-adapter-in-swift-repo/evidence/2026-12-08-baseline-bridged-vault-shipped.md) · by unknown agent (hc t14z)
- 2026-12-08T21:10:02Z · status: open -> verified; fix: specsync change re-baseline (spec-sync 2026-12-08 build) plus the hash-chained ledger entry in .specsync/rebaseline-ledger.jsonl; the strict walk is unchanged for repositories without a rewrite.. Fixed by spec-sync change add-specsync-change-re-baseline-one-human-gated-command-that-records-an-append-only-hash-chained-re-baseline-ledger (shipped+archived 2026-12-08) plus the real re-baseline ledger entry bridging 7a95648b to af6d0bd, approved by Leif ('Yes yes', pi chat). · by unknown agent (hc t14z)
