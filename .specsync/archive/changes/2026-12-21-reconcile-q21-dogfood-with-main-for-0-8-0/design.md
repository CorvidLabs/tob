---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: design
---

# Design

No visual change — no new UI. The design is the merge strategy:

- Direction: `git merge origin/main` into `q21-dogfood`, so the branch keeps its history and gains main's. Conflict rule: take main's structure (retired `hc` passthrough, `tob task` verbs, agent verbs), re-apply each q-21 fix on top (they are small, well-pinned behaviors).
- The README seat-shape `runtime` field is a one-field documentation addition matching REQ-core-25's field list.
- Version: single constant `TobKit.version` bumped to "0.8.0" so the CLI, SelfUpdate, and the version pin agree.
- Install: release build → `~/.local/bin/tob`; no launchd/config changes.