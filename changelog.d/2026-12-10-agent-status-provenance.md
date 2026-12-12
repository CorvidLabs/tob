# Changelog — agent-status provenance and XP honesty (q-5, q-3 finding 4)

- **Fixed**: `tob agent status` no longer prints `computed from  (0 rows)` beside a
  real ledger. The roster provenance line was built from `entries.first` — whoever
  sorts first in the roster — so with one hard-coded default scorecard it printed
  the first seat's empty source and its `0` row count next to the ledger's row
  count. The line now names a seated character that really has a scorecard
  (`scorecard: glm53 <path> (12 rows)`), says `scorecard: none (no seated
  character has <tob workspace>/docs/evidence/<seat>-scores.jsonl)` when none
  does, and never renders a blank path (`Sources/tob/Commands/AgentStatus.swift`).
- **Changed**: the scorecard and ledger are separate clauses on that line
  (`scorecard: … · ledger: … · witnessed … · unwitnessed … · <verify> · …`), so
  one source's row count can no longer be read as the other's.
- **Fixed**: ledger rows whose actor is not on the roster are counted and named
  instead of dropped silently. XP is awarded only where a row's `actor` equals a
  roster id (`Sources/TobKit/CharacterScorecard.swift`), so retired-seat and
  `none` rows paid nobody and an empty XP column looked like a broken one. The
  line now ends with e.g. `30 of 37 rows name an actor off the roster (none 20,
  flint 7, qwen38 3)`.
- **Changed**: the default scorecard is one file per seated character,
  `<tob workspace>/docs/evidence/<seat>-scores.jsonl`, instead of the single
  hard-coded `qwen4-scores.jsonl`; every other seat's evidence was unread
  before. The legacy path is still one of the per-seat defaults, so an existing
  `qwen4-scores.jsonl` keeps being read. A default that names no file is still
  skipped silently; an explicitly passed `--scorecard` that is unreadable still
  fails.
- **Added**: `AgentStatus.provenanceLine(...)` and
  `AgentStatus.defaultScorecardRelativePaths(seatIds:)` are pure and pinned by
  nine tests in `Tests/TobKitTests/AgentDefaultScorecardTests.swift`; the real
  command was run, not only the helpers.
