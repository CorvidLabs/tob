---
change: agent-status-provenance-and-xp-honesty
artifact: docs
---

# Docs

- `docs/DESIGN-character-layer.md` §11.5 (Panel render): re-pins the roster
  provenance line — the separate `scorecard:` and `ledger:` clauses, the
  `scorecard: none` wording, the off-roster row count — and the per-seat default
  `<tob workspace>/docs/evidence/<seat>-scores.jsonl` in place of the single
  hard-coded `qwen4-scores.jsonl`.
- `changelog.d/2026-12-10-agent-status-provenance.md`: new entry covering the
  blank-source fix, the clause split, the off-roster count and the per-seat
  default.
- The `--scorecard` option help in `Sources/tob/Commands/AgentStatus.swift` now
  names the per-seat default.
- No user-facing doc outside the repository claims the old line, so nothing else
  drifts.
