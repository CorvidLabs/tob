---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: tasks
---

# Tasks

- [x] T1: `Sources/TobKit/TobKit.swift` — add `public static let
      version`; instance `version` becomes an accessor on it.
- [x] T2: `Sources/tob/Tob.swift` — `CommandConfiguration` version reads
      `TobKit.version`; delete the literal.
- [x] T3: `Tests/TobKitTests/TobCommandTests.swift` — version test asserts
      CLI == instance == static constant, pinning 0.3.1.
- [x] T4: `swift build && swift test` green (144/0); this project's fledge
      defines no fmt/test/lint lanes (`fledge run fmt` -> Unknown task; the
      answer, not a failure); changelog entry written.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
