---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: plan
---

# Plan

## Approach

Two handlers in `Sources/tob/Tob.swift`; the TobKit `Quest` record layer is
untouched (records keep accepting any goal string from programmatic
callers; the validation is a CLI contract):

1. `QuestNew.run()`: before `Quest.newQuest`,
   `guard !goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
   else { throw ValidationError("quest new requires a non-empty goal") }`.
   The stored goal stays untrimmed.
2. `QuestLoop.run()`: after the `--json` early return, validate and handle
   the zero case before the loop:
   - `if let maxTicks, maxTicks < 0 { throw ValidationError("quest loop:
     --max-ticks must be 0 or more") }`
   - `if let maxTicks, maxTicks == 0 { return }` (zero ticks, exit 0).
   The loop body is otherwise unchanged.

## Out of scope

- `tob quest side` and `tob quest sub` have the same empty-goal pattern;
  the task names `quest new` only. Flagged as a possible follow-up, not
  decided here.
- Any change to `Quest` record storage or the `handoffNote` trimming that
  already exists.

## Steps

1. `QuestNew` empty-goal guard.
2. `QuestLoop` negative validation + zero-tick early return.
3. Tests in `Tests/TobKitTests/TobCommandTests.swift` (see testing.md).
4. `swift build && swift test`; `fledge run fmt/test/lint`; changelog entry.

## Risks

- Agents that scripted `quest new ""` as a placeholder get a usage error —
  the point of the change; announced in the changelog.
- `--max-ticks 0` exit code is 0 (a successful no-op), matching "stop after
  this many ticks" — documented in the delta so the reviewer can object.

## Constraints consulted

- Core spec "Loud failures": invalid arguments → plain `ValidationError`,
  non-zero exit (TOB-2, TOB-6).
- TOB-9: tests drive the real command handlers via `parseAsRoot` against a
  temp `TOB_QUESTS` root.
