# Lesson bundle: quest-invariants-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Quest-invariants-1
- **Kind**: Feature
- **Specs**: quest
- **Paths**: specs/quest/quest.spec.md
- **Acceptance**: The quest module spec's Invariants section carries all four invariants: (1) atomic quest-record writes (temp + rename), (2) the exclusive <TOB_QUESTS>/.lock for multi-record operations with lock-free single-file reads, (3) a quest is a pointer record never a second ledger, and (4) zero built-in worker names — Quest.isValidWorker and the invalidWorker error are removed, a subquest worker is any configured seat from ~/.config/tob/tob.toml (TOB_SEATS override), and tob agent <name> do quest <id> resolves the assigned worker onto that seat, refusing an unknown seat with a plain message naming the seats file. No source code changes: this restores the three invariants the agent-safety-1 Invariants-section delta replaced and adds the fourth.

## Evidence

- Verification commit: `0cf86226734d5d84cac36665fa2a7d8afcf618a3`
- Base commit: `e51078bf23de28cb3738a8fb90d47bd60cccc248`
- Verified by: `specsync check --spec quest`

## From the change's context.md

# Context

corvid-agent's tob#58 review @ ddd3bf9 found the Invariants-section delta of
agent-safety-1 replaced all three existing quest invariants with the new
worker rule. This change restores invariants 1-3 and adds the worker rule as
invariant 4. Spec text only; no source changes.

## From the change's testing.md

# Testing

Spec-only change: verified by inspection against Quest.swift's actual behavior
(atomic writes, .lock usage, pointer records — unchanged by agent-safety-1;
worker validation removed by agent-safety-1 and covered by its tests, 326/0).
`git diff main -- specs/quest/quest.spec.md` shows only the Invariants section
gaining invariant 4 and restoring 1-3.

## Where these lessons go

- `specs/quest/context.md`
