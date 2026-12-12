---
change: agent-status-provenance-and-xp-honesty
artifact: context
---

# Context

The 2026-12-08 daily facts roll-up (`~/Development/CorvidLabs/_report-facts/daily-facts-2026-12-08.md`)
reported that `tob agent status` printed `computed from  (0 rows)` while naming a
33-row evidence ledger, and flagged the XP column as untrustworthy. The read-only
investigation for q-3 finding 4 (`/tmp/q3-flags/REPORT.md`, tob main `54cdefb`)
found the cause and reproduced it live:

- `AgentStatus.render` built the roster provenance line from `entries.first`, the
  character that sorts first in the roster (`bonsai`). That character had no
  scorecard, so `CharacterSource` carried an empty `scorecardPath` and `rowCount`
  0, and the line printed a blank path beside the ledger's real row count.
- The only default scorecard was one hard-coded file
  (`docs/evidence/qwen4-scores.jsonl`), so every other seat's evidence was never
  read, and that one file is 0 bytes on this machine.
- XP is awarded only where a ledger row's `actor` equals a roster id
  (`CharacterScorecard.swift`), and 30 of 37 rows name `none`, `flint` or
  `qwen38` — actors that are not on the roster — so they paid nobody and nothing
  said so.

Constraints already known: `CharacterSource` is Codable and stored in
`$TOB_CHARACTERS/<id>.json`, so its shape is not to be changed lightly; the
design pins the roster render in `docs/DESIGN-character-layer.md` §11.5; TOB-9
requires tests to exercise the real command, not only pure helpers; TOB-6 forbids
failing silently.
