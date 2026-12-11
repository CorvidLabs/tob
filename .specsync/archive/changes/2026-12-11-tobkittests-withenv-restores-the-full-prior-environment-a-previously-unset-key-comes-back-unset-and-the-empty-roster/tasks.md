---
change: tobkittests-withenv-restores-the-full-prior-environment-a-previously-unset-key-comes-back-unset-and-the-empty-roster
artifact: tasks
---

# Tasks

1. Pin the bug red: add the `withEnv` restore pins to
   `Tests/TobKitTests/CharacterTests.swift` and run them against the unfixed
   helper; record the failure. **Done — 2 leak pins + 1 contract guard failed
   against the old helper (see `testing.md`).**
2. Fix the restore in the private `withEnv(_:)` of all five test files that carry a
   copy (`CharacterTests`, `EvidenceLedgerTests`, `PartyCastTests`,
   `OnboardLiveTests`, `OnboardTests`): remember the names that were unset before
   the call and `unsetenv` them on the way out, alongside restoring the names that
   had a value. Closure shape and every call site unchanged.
3. Drop the now-redundant `withEnvRestored` workaround in CharacterTests and point
   its two call sites at `withEnv`.
4. Degrade the empty-roster pointer to ASCII under a non-UTF-8 locale (or
   `--ascii`), the rule the panel and roster lines already follow, so
   `testAgentStatusNonUTF8LocaleFallsBackToAscii` passes with genuine isolation.
5. Full `swift test` and `python3 tools/lint_limits.py`; changelog entry and a
   cases file for the pins.
