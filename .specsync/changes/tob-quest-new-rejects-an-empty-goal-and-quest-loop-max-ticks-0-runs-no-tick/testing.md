---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: testing
---

# Testing

New tests in `Tests/TobKitTests/TobCommandTests.swift`, real path via
`parseAsRoot` + a temp `TOB_QUESTS` root (same pattern as the existing
quest tests):

1. `testQuestNewRejectsEmptyGoal`: `QuestNew.parseAsRoot([""])` + `run()`
   throws a non-zero error (ValidationError); the quest root still holds no
   quest record (no `q-1` directory, no `.tmp-*` debris). Repeat with
   `["   "]` (whitespace-only). Fails before the change: today both create
   a quest with an empty goal.
2. `testQuestLoopMaxTicksZeroRunsNoTick`: create a waiting quest, then
   `QuestLoop.parseAsRoot(["q-1", "--max-ticks", "0", "--interval", "0"])`
   + `run()` → captured stdout is empty, no `ExitCode`, and the quest is
   still `waiting`. Fails before the change: one tick line is printed.
3. `testQuestLoopRejectsNegativeMaxTicks`: `["q-1", "--max-ticks", "-1"]`
   → non-zero ValidationError; the quest is untouched.
4. `testQuestLoopMaxTicksOneStillPrintsOneTick` (old input): waiting quest,
   `["q-1", "--max-ticks", "1", "--interval", "0"]` → exactly one tick line,
   quest still `waiting`. Guards that the zero-tick change did not break
   N ≥ 1.

Whole-package: `swift build && swift test` stays green, including the
existing `QuestTests` record-layer tests (unchanged file).
