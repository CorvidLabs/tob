---
change: ci-sync-test-gated-author-and-cross-run-dedup
artifact: design
---

# Design

No structural change: the checks live in `LedgerCISync.run()` beside the
existing gh read; the roster lookup reuses the one tob-owned seats config
read; dedup keys stay (beneficiary, kind, work item).
