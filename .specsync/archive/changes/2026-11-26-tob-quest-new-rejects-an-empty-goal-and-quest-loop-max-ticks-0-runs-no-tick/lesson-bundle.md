# Lesson bundle: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob quest new rejects an empty goal and quest loop --max-ticks 0 runs no tick
- **Kind**: Feature
- **Specs**: core
- **Paths**: <redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: a) 'tob quest new ""' (and a whitespace-only goal) exits non-zero with a plain usage error naming the empty goal and creates no quest record (root byte-identical before/after). Real-path test via QuestNew.parseAsRoot against a temp TOB_QUESTS root. b) 'tob quest loop <id> --max-ticks 0' runs ZERO ticks: prints no tick line, exits 0 immediately, and leaves the quest in its prior status (real-path test with --interval 0 so a stray tick cannot sleep). c) '--max-ticks' below 0 is a plain usage error. d) Old input still passes: --max-ticks 1 on a waiting quest prints exactly one tick line and stops; a done quest still returns after its tick.

## Evidence

- Verification commit: `8d3c50daec1c3f080cf1138c27cb28cca30f6cc2`
- Base commit: `f2d5f04ca76cae6bcfd4d6a946e6cc8ba8cd9aa3`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Two dogfood findings in the quest record layer (`Sources/tob/Tob.swift`,
handlers `QuestNew` and `QuestLoop`; records in `Sources/TobKit/Quest.swift`
stay untouched):

1. **Empty goal.** `tob quest new ""` (or a whitespace-only goal) creates a
   quest record whose goal is empty — a pointer record that carries no
   objective. ArgumentParser accepts an empty string for a required
   `@Argument`; nothing downstream validates it. The core spec's
   "Loud failures" constraint says invalid arguments throw a plain
   `ValidationError`.
2. **`--max-ticks 0` still ticks once.** `QuestLoop.run()` prints the tick
   line, increments `ticks`, and only then checks `ticks >= maxTicks` — so
   `--max-ticks 0` runs one tick. "Stop after this many ticks" with 0 ticks
   should run no tick at all. `--max-ticks -1` (and lower) is accepted and
   also ticks once.

Record note: `affected_paths` stores the CLI source file redacted
(`<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`);
the real path is `Sources/tob/Tob.swift` (host-name collision,
seats-harness option-1 precedent).

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
