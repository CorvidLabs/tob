---
id: tobkittests-withenv-restores-the-full-prior-environment-a-previously-unset-key-comes-back-unset-and-the-empty-roster
state: verifying
type: bug_fix
base_commit: 30f306ec1d657e63871f7678b45112d3cad6559b
---

# TobKitTests withEnv restores the full prior environment (a previously-unset key comes back unset), and the empty-roster pointer degrades to ASCII under a non-UTF-8 locale — the isolation fix exposes that pointer as the whole LC_ALL=C output

## Intent

TobKitTests withEnv restores the full prior environment (a previously-unset key comes back unset), and the empty-roster pointer degrades to ASCII under a non-UTF-8 locale — the isolation fix exposes that pointer as the whole LC_ALL=C output

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- (1) testWithEnvRemovesAKeyThatWasUnsetBeforeTheCall sets a key the test process does not carry through withEnv and asserts getenv is nil after the call: it FAILS against the pre-fix helper and PASSES after. (2) testWithEnvDoesNotLeakOneSectionsValueIntoASectionThatNeverSetsIt runs one withEnv section that sets TOB_SEATS and a following section that does not, and asserts the second sees the process's PRIOR TOB_SEATS: it FAILS before, PASSES after (the mechanism behind testAgentStatusNonUTF8LocaleFallsBackToAscii passing by accident). (3) testWithEnvRestoresThePriorValueOfAKeyTheBodyOverwroteOrCleared pins that restoring is exact: a key that held a value comes back with exactly that value, including when the body overwrote or cleared it (a guard, green before and after). (4) The restore is corrected in all five test files that carry a private withEnv copy, so no key leaks process-wide. (5) The empty-roster pointer degrades to ASCII under LC_ALL=C (or --ascii) exactly like the panel and roster lines, so testAgentStatusNonUTF8LocaleFallsBackToAscii passes with genuine isolation; under a UTF-8 locale the pointer's text is unchanged. (6) The full swift test suite is green and python3 tools/lint_limits.py exits 0.

## No-spec Rationale

Test-infrastructure plus the one product defect the isolation fix exposes. (a) TobKitTests' private withEnv(_:) saved prior values in a [String: String?] dictionary, whose subscript drops a nil, so a key that was UNSET before the call was never unset afterwards and leaked into every later test in the process; no canonical requirement owns test hygiene or isolation (grep over specs/*/requirements.md: ci owns runner/lint gates, core owns product behaviour). (b) With the leak gone, the roster section of testAgentStatusNonUTF8LocaleFallsBackToAscii is genuinely empty under LC_ALL=C, so its whole output is the REQ-core-27 empty-roster pointer, whose em dash is printed raw: the ASCII rule the panel and roster lines already follow (the code cites REQ-core-27 for it) is not stated in any requirement's text, so no requirement text changes here either; the fix makes the pointer follow the same rule the neighbouring code already applies. TOB-9 (tests exercise the real behaviour) is served by honest per-test isolation.
