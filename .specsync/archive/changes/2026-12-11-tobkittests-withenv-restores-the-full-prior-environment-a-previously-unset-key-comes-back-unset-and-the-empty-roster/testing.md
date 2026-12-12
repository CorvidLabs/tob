---
change: tobkittests-withenv-restores-the-full-prior-environment-a-previously-unset-key-comes-back-unset-and-the-empty-roster
artifact: testing
---

# Testing

## The bug is proven red first

Two leak pins were added to `Tests/TobKitTests/CharacterTests.swift` and run
against the **unfixed** helper before the fix (same build, helper reverted to its
old `saved[name] = getenv(name).map { … }` form). Real output:

```
Test Case '-[TobKitTests.CharacterTests testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt]' started.
CharacterTests.swift:1395: error: XCTAssertEqual failed: ("Optional("…/tob-characters-seats-6705BC4D-…/tob.toml")") is not equal to ("nil")
Test Case '-[TobKitTests.CharacterTests testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall]' started.
CharacterTests.swift:1376: error: XCTAssertNil failed: "0x0000007860c58195"
	 Executed 3 tests, with 3 failures (0 unexpected) in 0.178 seconds
```

The third test in that run asserted the wrong contract (that clearing a key inside
the body leaves it unset afterwards); restore is exact, so the prior value comes
back. That assertion was corrected into the guard test
`testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared`, which is green
before and after the fix.

## What is pinned after the fix

- `testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall` — a key the process did not
  carry is gone when `withEnv` returns.
- `testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt` — one
  section's `TOB_SEATS` never reaches the next section that does not set it.
- `testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared` — restore is
  exact in both directions.
- `testAgentStatusNonUTF8LocaleFallsBackToAscii` — passes with genuine isolation;
  it failed for real once the leak closed (the empty roster's pointer printed a
  raw em dash under `LC_ALL=C`), which is the product half of this change.

## Commands

- `swift test --filter 'testWithEnv|testAgentStatusNonUTF8LocaleFallsBackToAscii'`
- the full `swift test` suite
- `python3 tools/lint_limits.py`

## Results (2026-12-11, this checkout, branch q14-withenv-envleak)

- `swift test --filter 'testWithEnv|testAgentStatusNonUTF8LocaleFallsBackToAscii|testAgentStatusEmptyRosterMessage'`
  — 6 tests, 0 failures, exit 0 (`testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall`,
  `testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt`,
  `testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared`,
  `testAgentStatusNonUTF8LocaleFallsBackToAscii`, and both empty-roster pointer pins).
  Before the product half of this change, that same filter failed exactly one test:
  `testAgentStatusNonUTF8LocaleFallsBackToAscii`, "roster under LC_ALL=C must contain
  no non-ASCII bytes: no seats configured at …/tob.toml — the one seats file …" —
  the raw em dash in the pointer.
- Full `swift test` — 750 tests, 0 failures, 1 skipped (the live-oMLX onboard
  honest skip), exit 0.
- `python3 tools/lint_limits.py` (and `fledge run lint`) — exit 0, clean.
- Case `TC-core-test-env-isolation-restore` run through `chough cases run` —
  passed; observations
  `2026-12-11-tc-core-test-env-isolation-restore`,
  `2026-12-11-q14-withenv-restore-red-proof`,
  `2026-12-11-q14-withenv-restore-green`,
  `2026-12-11-q14-lint-clean` in the session's `evidence/`.
