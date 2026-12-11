# Lesson bundle: tobkittests-withenv-restores-the-full-prior-environment-a-previously-unset-key-comes-back-unset-and-the-empty-roster

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: TobKitTests withEnv restores the full prior environment (a previously-unset key comes back unset), and the empty-roster pointer degrades to ASCII under a non-UTF-8 locale — the isolation fix exposes that pointer as the whole LC_ALL=C output
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Tests/TobKitTests, Sources/tob/Commands/AgentStatus.swift, .chough/cases/core.test-env-isolation.cases.toml, changelog.d/2026-12-11-q14-withenv-envleak.md
- **Acceptance**: (1) testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall sets a key the test process does not carry through withEnv and asserts getenv is nil after the call: it FAILS against the pre-fix helper and PASSES after. (2) testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt runs one withEnv section that sets TOB_SEATS and a following section that does not, and asserts the second sees the process's PRIOR TOB_SEATS: it FAILS before, PASSES after (the mechanism behind testAgentStatusNonUTF8LocaleFallsBackToAscii passing by accident). (3) testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared pins that restoring is exact: a key that held a value comes back with exactly that value, including when the body overwrote or cleared it (a guard, green before and after). (4) The restore is corrected in all five test files that carry a private withEnv copy, so no key leaks process-wide. (5) The empty-roster pointer degrades to ASCII under LC_ALL=C (or --ascii) exactly like the panel and roster lines, so testAgentStatusNonUTF8LocaleFallsBackToAscii passes with genuine isolation; under a UTF-8 locale the pointer's text is unchanged. (6) The full swift test suite is green and python3 tools/lint_limits.py exits 0.

## Evidence

- Verification commit: `2f73213499b8e29cf205e34fce8d73bb4c5ab41c`
- Base commit: `30f306ec1d657e63871f7678b45112d3cad6559b`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

# Context

## What led here

The q13 change (`tob agent status`: the empty-roster pointer names the seats path
actually resolved) reported this test-infrastructure bug instead of fixing it, out
of its own scope — see
`.specsync/archive/changes/2026-12-11-tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the/testing.md`,
"Test-isolation note (found while pinning, pre-existing, NOT fixed here)":

`Tests/TobKitTests/CharacterTests.swift`'s private `withEnv(_:)` saved the prior
value of every variable it touches with

```swift
var saved: [String: String?] = [:]
saved[name] = getenv(name).map { String(cString: $0) }
```

For a variable that was **unset** before the call the right-hand side is `nil`,
and assigning `nil` to a `[String: String?]` subscript **removes the key** instead
of storing an "unset" marker. The restore loop never sees that key and never
`unsetenv`s it, so the test's value stays in the process environment and leaks
into every later test in the same xctest process. The suite passes today only
because most handler tests overwrite the same keys (`TOB_SEATS`, `TOB_CONFIG_HOME`,
`LC_ALL`) in a lucky order, and
`testAgentStatusNonUTF8LocaleFallsBackToAscii` passes by accident: its panel
section leaks a populated flint seats file into its own roster section.

q13 worked around the gap locally with a `withEnvRestored` helper in
CharacterTests (snapshot set values and previously-unset names, restore both). That
workaround is the shape this change generalises into `withEnv` itself.

## What the isolation fix exposed

With the leak closed, the roster section of
`testAgentStatusNonUTF8LocaleFallsBackToAscii` is genuinely empty under
`LC_ALL=C` (no seats file at the overridden config home), so its whole output is
the REQ-core-27 empty-roster pointer — which
`Sources/tob/Commands/AgentStatus.swift` printed with a raw em dash. The panel and
roster lines next to it already degrade to ASCII when the terminal is not UTF-8
(`ascii || !localeIsUTF8(env)` → `CharacterPanelRenderer.asciiify`), the code citing
REQ-core-27 for that rule; the pointer did not. That is the latent product finding
q13 also reported, and this change fixes it so the suite is green under honest
isolation. No requirement's text states the ASCII rule, so no canonical text
changes.

## Constraints and decisions

- The defective helper is copied privately in five test files: `CharacterTests`,
  `EvidenceLedgerTests`, `PartyCastTests`, `OnboardLiveTests`, `OnboardTests`. The
  leak is process-wide, so fixing only CharacterTests would leave the same defect
  live in the other four; all five get the same corrected restore. No shared helper
  type is introduced — the fix stays inside the existing private helpers, so no
  call site changes.
- The helper keeps its closure-based shape (`withEnv(_ vars: [String: String?],
  _ body: …)`); only the save/restore internals change.
- Restore is EXACT, in both directions: a key that had a value comes back with that
  value (even when the body cleared it for the duration of the call), and a key
  that was unset comes back unset.
- `withEnvRestored` in CharacterTests becomes redundant and is removed; its two
  call sites call `withEnv` directly.
- Bug proven red first: the two leak pins were run against the unfixed helper and
  failed (recorded in `testing.md`).

## Provenance of the change record

The first draft of this change was created with `Tests/TobKitTests` only, before
the exposure above was observed. It was never approved and its workspace was
removed; this change is the same work with the exposure included. Recorded here so
a reader of `.specsync` history is not left guessing where the narrower id went.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
