---
id: quest-invariants-1
state: verifying
type: feature
base_commit: e51078bf23de28cb3738a8fb90d47bd60cccc248
---

# Quest-invariants-1

## Intent

quest-invariants-1

## Affected Canonical Specs

- `quest`

## Acceptance Criteria

- The quest module spec's Invariants section carries all four invariants: (1) atomic quest-record writes (temp + rename), (2) the exclusive <TOB_QUESTS>/.lock for multi-record operations with lock-free single-file reads, (3) a quest is a pointer record never a second ledger, and (4) zero built-in worker names — Quest.isValidWorker and the invalidWorker error are removed, a subquest worker is any configured seat from ~/.config/tob/tob.toml (TOB_SEATS override), and tob agent <name> do quest <id> resolves the assigned worker onto that seat, refusing an unknown seat with a plain message naming the seats file. No source code changes: this restores the three invariants the agent-safety-1 Invariants-section delta replaced and adds the fourth.

## No-spec Rationale

Not applicable
