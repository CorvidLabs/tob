---
id: 2026-12-06-the-2026-12-05-rewrite-orphaned-the-specsync-workflow-v2
title: The 2026-12-05 rewrite orphaned the specsync workflow-v2 baseline cutoff
type: journal
tags: [chough/journal, chough/learned]
date: 2026-12-06
time: 2026-12-06T03:42:26Z
kind: learned
links: [.specsync/workflow-v2-baseline.json]
actor:
  - terminal: t1pr
---
# The 2026-12-05 rewrite orphaned the specsync workflow-v2 baseline cutoff

A path/email rewrite force-pushed every branch on 2026-12-05 and orphaned .specsync/workflow-v2-baseline.json: its cutoff_commit a52659e ("Testing map: vault") is unreachable from any rewritten branch, so specsync change status, answer and check all exit 1 with "workflow-v2 baseline cutoff must be an ancestor of its introduction's first parent", and chough checkpoint --native-change refuses with the same error.

Diagnosis that works: read the cutoff from the JSON, git cat-file -t it, git merge-base --is-ancestor <cutoff> HEAD, find the rewritten twin by subject with git log HEAD --grep, then test that twin against the introducing commit's first parent. Here the twin c717cae passes.

specsync doctor reports the finding, but its suggested fix (restore the record from Git, or remove the stray directory) does not apply. Re-pointing the cutoff or restoring the pre-rewrite lineage is a human call.

Read more: [.specsync/workflow-v2-baseline.json](../../.specsync/workflow-v2-baseline.json)
