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

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-18 (empty-goal rejection; --max-ticks 0/-1) | `swift test` (full suite after review round 4 item 7): `Executed 153 tests, with 0 failures` — exit 0; `swift build` exit 0. Review round 4: both --max-ticks guards moved ABOVE the --json branch (an invalid argument is a usage error on every path) and `testQuestLoopJSONRejectsNegativeMaxTicks` added: `quest loop q-1 --json --max-ticks -1` throws a usage error (pre-fix: exit 0 with the JSON snapshot), quest left waiting. New `TobCommandTests` (real-path command tests, temp `TOB_QUESTS`): `testQuestNewRejectsEmptyGoal` — `QuestNew.parseAsRoot([""])` and `["   "]` both throw and the quest root stays empty (no record, no `.tmp-*` debris); pre-fix both created a goal-less quest. `testQuestLoopMaxTicksZeroRunsNoTick` — captured stdout is empty, no ExitCode, quest still `waiting`; mutation check: removing the zero-tick early return makes this test fail (one tick line printed, the old behaviour) — caught, reverted green. `testQuestLoopRejectsNegativeMaxTicks` — `--max-ticks -1` throws a usage error, quest untouched. `testQuestLoopMaxTicksOneStillPrintsOneTick` (old input) — exactly one `GOAL q-1 …` tick line, quest still `waiting`. Existing `QuestTests` record-layer tests unchanged and green. |
