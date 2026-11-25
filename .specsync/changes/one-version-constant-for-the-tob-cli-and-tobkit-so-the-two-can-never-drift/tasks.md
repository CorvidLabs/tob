---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: tasks
---

# Tasks

- [ ] T1: `Sources/TobKit/TobKit.swift` — add `public static let
      version`; instance `version` becomes an accessor on it.
- [ ] T2: `Sources/tob/Tob.swift` — `CommandConfiguration` version reads
      `TobKit.version`; delete the literal.
- [ ] T3: `Tests/TobKitTests/TobCommandTests.swift` — version test asserts
      CLI == instance == static constant, pinning 0.3.1.
- [ ] T4: `swift build && swift test` green; `fledge run fmt`, `fledge run
      test`, `fledge run lint`; changelog entry
      `changelog.d/2026-11-25-<change-id>.md`.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
