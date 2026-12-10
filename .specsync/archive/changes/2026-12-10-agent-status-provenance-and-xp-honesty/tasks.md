---
change: agent-status-provenance-and-xp-honesty
artifact: tasks
---

# Tasks

- [x] Per-seat default scorecard paths (`defaultScorecardDirectoryRelativePath`,
      `defaultScorecardRelativePaths(seatIds:)`) and the `--scorecard` help text.
- [x] Build the defaults from the roster; skip missing defaults, fail on an
      unreadable explicit path.
- [x] `AgentStatus.provenanceLine`: name a source-having character or say
      `scorecard: none`; separate scorecard and ledger clauses; count off-roster
      ledger rows.
- [x] Tests: nine cases in `AgentDefaultScorecardTests`, including the old blank
      path and the silent off-roster drop.
- [x] Run the real `tob agent status` against the clone as its workspace.
- [x] `docs/DESIGN-character-layer.md` §11.5 re-pinned; `changelog.d` entry.
- [x] Full suite (662 tests, 1 skip, 0 failures) and `tools/lint_limits.py` clean.
- [x] Human approval of the change definition — Leif's standing pre-approval for the q-5 ship gate (pi chat, 2026-12-10: "Pre-approve ship gates for core18 docs sweep + q-5 provenance fix").
