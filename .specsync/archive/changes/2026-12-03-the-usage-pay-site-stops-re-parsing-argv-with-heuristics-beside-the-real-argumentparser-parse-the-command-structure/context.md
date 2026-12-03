---
change: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure
artifact: context
---

# Context

## What led here

Fable's round-5 product review (2026-11-29/30) found the usage pay site re-parses
argv with hand-rolled flag-skipping heuristics (Tob.swift:126 region) beside the real
ArgumentParser parse. A boolean flag is treated as value-taking, so a flag in the
wrong position shifts the derived work item: `tob agent --json status` and
`tob agent status --json` can key different usage rows. Leif asked for the two
council-approved 9/10 follow-ups drafted as SpecSync changes; this is the pay-site
one (his "Chough changes? Spec-sync change? Yes").

## Constraints

- The pinned REQ-core-41 semantics stay: one award per (seat, verb, target), 20-row
  daily cap, capped rows are honest 0-XP, witnessed rows win (F10, e16c3cb).
- The parse-once refactor must not change any observable pay amount for
  well-formed commands — only the mis-keying class disappears.
- Tests drive the behavior: flag-before-target, flag-after-target, boolean positions
  across agent/image/omlx verbs.
