---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: context
---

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
