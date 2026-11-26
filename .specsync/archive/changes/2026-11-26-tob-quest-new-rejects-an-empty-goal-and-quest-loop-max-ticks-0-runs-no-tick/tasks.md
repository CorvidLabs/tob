---
change: tob-quest-new-rejects-an-empty-goal-and-quest-loop-max-ticks-0-runs-no-tick
artifact: tasks
---

# Tasks

- [x] T1: `Sources/tob/Tob.swift` — `QuestNew` empty-goal guard;
      `QuestLoop` negative `--max-ticks` validation and zero-tick early
      return.
- [x] T2: `Tests/TobKitTests/TobCommandTests.swift` — empty-goal,
      whitespace-goal, zero-tick, negative-tick and one-tick regression
      tests.
- [x] T3: `swift build && swift test` green (148/0); this project's fledge
      defines no fmt/test/lint lanes (`fledge run fmt` -> Unknown task; the
      answer, not a failure).
- [x] T4: changelog entry `changelog.d/2026-11-25-<change-id>.md`; docs pass
      per docs.md.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
