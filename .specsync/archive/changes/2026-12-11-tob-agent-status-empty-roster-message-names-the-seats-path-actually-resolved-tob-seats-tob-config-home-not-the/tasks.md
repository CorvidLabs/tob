---
change: tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the
artifact: tasks
---

# Tasks

- [x] Delta: REQ-core-27 MODIFIED — full new text plus the resolved-path sentence and one acceptance criterion (deltas/core.md)
- [x] `AgentStatus.render` empty-roster message names the resolved seats path via `SeatsConfig.seatsFileURL(env:home:)` (same resolution as the roster load and daemon status)
- [x] Pins in `Tests/TobKitTests/CharacterTests.swift`: `TOB_SEATS` override named; `TOB_CONFIG_HOME` override named; no-override default unchanged — all through the real command handler (plus `withEnvRestored` so the new tests leak no environment)
- [x] Full `swift test` green — 747 tests, 1 skipped, 0 failures (baseline main @ 7d58d0c: 745/1/0) — and `python3 tools/lint_limits.py` clean (numbers in testing.md)
- [x] Changelog entry `changelog.d/2026-12-11-q13-status-override.md`

Human gates (plain text, not checkboxes):

- Scope approval of this change belongs to Leif; it is not recorded here.
- The implementation review at accept belongs to Leif; it is not recorded here.
