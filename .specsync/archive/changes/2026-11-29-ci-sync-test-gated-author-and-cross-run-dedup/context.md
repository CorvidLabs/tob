---
change: ci-sync-test-gated-author-and-cross-run-dedup
artifact: context
---

# Context

The corvid-agent review of PR #59 flagged two valid AC gaps (author paid
whatever the caller names, no test check; dedup only in-run so a second sync
re-appends). Leif directed the fan-out fix 2026-11-29. REQ-core-39's AC
("pay green runs with new tests") already promises this; the code
under-implemented it.
