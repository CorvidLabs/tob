---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: tasks
---

# Tasks

- [x] T1: `Sources/tob/Tob.swift` — missing-root fail-fast; failure
      recording in both unavailable-catches; injectable client init.
- [x] T2: `Tests/TobKitTests/TobCommandTests.swift` — the three doctor tests
      (missing root, missing binaries via injected clients, success path
      with fake zero-exit children).
- [x] T3: `swift build && swift test` green (144/0); this project's fledge
      defines no fmt/test/lint lanes (`fledge run fmt` -> Unknown task; the
      answer, not a failure).
- [x] T4: changelog entry `changelog.d/2026-11-25-<change-id>.md`; docs pass
      per docs.md.

Human gates (plain text, not tasks):
- Scope approval of this change (definition gate) — held at plan.
- Implementation review at accept — held after `change check`.
