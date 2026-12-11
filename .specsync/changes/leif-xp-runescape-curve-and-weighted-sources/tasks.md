---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: tasks
---

# Tasks

- [x] Deltas: full new text of REQ-core-26, REQ-core-38, REQ-core-41 in deltas/core.md; applied to specs/core/requirements.md
- [x] XpSourcesConfig (xp.toml load, defaults, unknown-source refusal, name map) + tests
- [x] classic curve (CharacterConfig validation, CharacterMath thresholds, cap 99) + threshold pins
- [x] Ledger confidence field (lenient, hash-stable) + witnessed change-award scaling + floor/full pins
- [x] Usage award/cap from xp.toml through Tob.payUsageXP and recordUsageOnce + pins
- [x] AgentStatus name map on scorecards and ledger actors + pins
- [x] Runtime sources: requests (unique model ids, shared pays none), tokens-per-second (own session only) + pins
- [x] Panel + JSON: four source bars with provenance, XP into next threshold
- [x] Flint extract pin: level 0, 85 XP at curve sqrt
- [x] Full `swift test` green; `python3 tools/lint_limits.py` clean
- [x] Temp-home `tob agent status` live render with the four seats
- [x] Commit + PR (no merge)