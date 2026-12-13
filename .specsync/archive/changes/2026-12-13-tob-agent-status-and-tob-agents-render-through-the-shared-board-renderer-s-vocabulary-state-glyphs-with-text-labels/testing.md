---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: testing
---

# Testing

# Testing

Planned pins (red first): glyph+label pairing on both commands; zero ANSI escapes
when color disabled; byte-identical repeat renders; purity (no I/O in renderer
path); JSON keys unchanged. Full suite before any handoff.

## Evidence (2026-12-12, worker q-18-3)

Red phase (commit c7a9caa, before any source edit):

| Pin | File | Red result |
|---|---|---|
| testAgentsCommandRealRunRendersBoardGlyphsAndLabelPerAgentState | Tests/TobKitTests/TobCommandTests.swift | FAILED — got `● w-one — live (herdr)`, expected `🟢 w-one — live (herdr)` (glyph+label), no `●`, reason/cap lines kept, no ANSI, byte-identical twice |
| testAgentStatusRealRunPartyTableRendersGlyphAndLabelPerState | Tests/TobKitTests/TobCommandTests.swift | FAILED — state cell had no glyph (`🟢 working` / `⬜ idle` pins failed); count line, dash suffixes, no-ANSI, determinism passed |
| testAgentStatusAsciiPartyTableDegradesTheGlyphAndKeepsTheLabel | Tests/TobKitTests/TobCommandTests.swift | FAILED — `- working` pin failed (no degraded glyph yet); label carried through |
| testAgentStatusJSONOutputKeysUnchangedByTheBoardVocabulary | Tests/TobKitTests/TobCommandTests.swift | passed in red (guard: --json keys/exit code unchanged by the vocabulary) |

`swift test --filter` on the 4 pins: Executed 4 tests, with 6 failures, exit 1.

Green phase (implementation commit):

| Check | Command | Result |
|---|---|---|
| Full suite | `swift test` | 810 tests, 0 failures, 1 skipped, exit 0 |
| Lint | `python3 tools/lint_limits.py` | clean, exit 0 |
| New seam pins | BoardRendererTests (3 new: mapping, unknown-state honesty, colorDecision) + TobCommandTests (2 new: report/party-table glyph+label, color, determinism) | all pass |
| Updated old-vocabulary pins | AgentsLiveTests `● t14z — live (herdr)` → `🟢 t14z — live (herdr)`; PartyDpsTests renderPartyTable call site | pass |

Real-path evidence: the pins run the built command through fake `hc` on PATH /
`TOB_HC` with a temp HOME and isolated env — no RPC, no mock server, no daemon.
ASCII degradation verified under LC_ALL=C (q-14 lesson: asciiify maps the glyph
to `-`, the label keeps the meaning).

