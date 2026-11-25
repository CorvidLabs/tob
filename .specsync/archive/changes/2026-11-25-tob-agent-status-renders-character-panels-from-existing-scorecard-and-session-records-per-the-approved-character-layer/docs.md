---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: docs
---

# Docs

## Docs impact

- `docs/DESIGN-character-layer.md` §8 (implementation slice): status note —
  slice 1 (v0) shipped: `tob agent status` renders the §5 panel read-only
  from the scorecard evidence and the quest store; the ledger (§6), the
  `~/.local/share/tob/characters/` writer and `tob agent update`, and
  `--explain` remain deferred; the chough ≥ 50 completion stand-in is
  named as the v0 approximation of the ledger tie.
- `README.md` "Everyday commands" / command reference: a line for
  `tob agent status [--panel <name>] [--json]`.
- `specs/core/core.spec.md`: `files:` front matter gains
  `Sources/TobKit/Character.swift` (direct at definition time, per the
  fix-19 / release-0-3-1 precedent; the core module owns the new file).
- `changelog.d/`: an entry for the new command (feature), per the repo's
  existing entry format.
- `docs/QUEST.md`, `docs/AGENTS.md`: no change (quest records are consumed
  read-only; the model team is unchanged).
