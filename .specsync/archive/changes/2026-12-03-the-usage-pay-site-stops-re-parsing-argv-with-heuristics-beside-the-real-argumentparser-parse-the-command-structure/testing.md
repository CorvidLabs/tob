---
change: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure
artifact: testing
---

# Testing

- Unit: UsageXPTests flag-position matrix (T2) — red before, green after.
- Full suite: `swift test` 384+ green.
- Real path: install the debug binary, run `tob agent flint status` /
  `tob agent status --json` / `tob image list-models` with TOB_LEDGER pointed at a
  temp ledger and confirm the usage row's work item is identical regardless of
  boolean-flag position.
