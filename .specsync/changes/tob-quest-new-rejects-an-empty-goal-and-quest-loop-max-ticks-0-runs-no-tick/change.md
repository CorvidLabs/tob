---
id: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
state: verifying
type: feature
base_commit: f2d5f04ca76cae6bcfd4d6a946e6cc8ba8cd9aa3
---

# Tob quest new rejects an empty goal and quest loop --max-ticks 0 runs no tick

## Intent

tob quest new rejects an empty goal and quest loop --max-ticks 0 runs no tick

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- a) 'tob quest new ""' (and a whitespace-only goal) exits non-zero with a plain usage error naming the empty goal and creates no quest record (root byte-identical before/after). Real-path test via QuestNew.parseAsRoot against a temp TOB_QUESTS root. b) 'tob quest loop <id> --max-ticks 0' runs ZERO ticks: prints no tick line, exits 0 immediately, and leaves the quest in its prior status (real-path test with --interval 0 so a stray tick cannot sleep). c) '--max-ticks' below 0 is a plain usage error. d) Old input still passes: --max-ticks 1 on a waiting quest prints exactly one tick line and stops; a done quest still returns after its tick.

## No-spec Rationale

Not applicable
