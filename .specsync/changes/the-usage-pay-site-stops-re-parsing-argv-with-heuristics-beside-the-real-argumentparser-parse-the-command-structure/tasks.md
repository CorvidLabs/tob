---
change: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure
artifact: tasks
---

# Tasks

- [x] T1: `Sources/tob/Tob.swift` — replace the argv-scanning flag-skipping helper
      (the :126 heuristic) with verb/target derived from the parsed
      ArgumentParser command structure at each paying entry point.
- [x] T2: `Tests/TobKitTests/UsageXPTests.swift` — pin flag-position cases:
      flag before target, flag after target, boolean flags at every position,
      for agent/image/omlx verbs; assert the keyed work item is identical.
- [x] T3: full `swift test` green; changelog.d entry describing the mis-keying fix.
