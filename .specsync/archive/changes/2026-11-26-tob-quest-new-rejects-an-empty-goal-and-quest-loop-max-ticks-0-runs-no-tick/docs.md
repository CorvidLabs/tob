---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: docs
---

# Docs

- `tob quest new --help` / `tob quest loop --help` text: unchanged (the
  rejection and the zero-tick semantics are plain usage errors and the
  documented "stop after this many ticks").
- Changelog: `changelog.d/2026-11-25-<change-id>.md` — "quest new rejects an
  empty goal; quest loop --max-ticks 0 runs no tick (was: one), negative
  --max-ticks is a usage error".
