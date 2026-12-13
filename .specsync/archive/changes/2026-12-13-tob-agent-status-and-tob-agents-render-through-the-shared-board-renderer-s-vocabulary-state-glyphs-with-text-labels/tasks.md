---
change: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
artifact: tasks
---

# Tasks

# Tasks

- [x] Chough session + criterion mapping (TOB-18, session 2026-12-12-tob18-agent-vocabulary)
- [x] SpecSync change created; interview answered; delta REQ-core-board-4 drafted
- [x] Red-first pins (worker) — 4 pins in Tests/TobKitTests/TobCommandTests.swift committed red (c7a9caa): 3 vocabulary pins failed on today's output (`● w-one — live (herdr)` bullet, no glyph in the state column, no ASCII-degraded glyph), the JSON guard pin passed (behavior preserved). 4 tests, 6 failures, exit 1.
- [x] Implementation (worker) — BoardStatus.agentState (word→status mapping, unknown→waiting, case-insensitive), BoardRenderer.colorDecision (terminal + NO_COLOR), AgentsLive.report(cap:color:) and renderPartyTable(_:color:) render through BoardRenderer; AgentsCommand/AgentStatus keep only the color decision (isatty + environment); asciiify degradation preserved for --ascii/C locale.
- [x] Full suite + lint + evidence (worker) — swift test: 810 tests, 0 failures, 1 skipped, exit 0; tools/lint_limits.py: clean, exit 0.
