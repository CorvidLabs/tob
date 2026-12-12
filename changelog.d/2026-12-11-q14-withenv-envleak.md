# Changelog — test isolation: `withEnv` restores the exact prior environment, and the empty-roster pointer degrades to ASCII

- **Fixed (tests)**: the private `withEnv(_:)` helper in the Swift test suite saved
  prior values in a `[String: String?]` dictionary, whose subscript drops a `nil`,
  so a variable that was **unset** before the call was never remembered and never
  `unsetenv`'d afterwards. Every test's `TOB_SEATS` / `TOB_CONFIG_HOME` / `LC_ALL`
  (and any other key it set) leaked into every later test in the process; the suite
  passed only because tests overwrite the same keys in a lucky order, and
  `testAgentStatusNonUTF8LocaleFallsBackToAscii` passed by accident — its panel
  section leaked a populated seats file into its own roster section. All five copies
  of the helper (`CharacterTests`, `EvidenceLedgerTests`, `PartyCastTests`,
  `OnboardLiveTests`, `OnboardTests`) now remember the names that were unset and
  remove them on the way out; restore is exact in both directions. The q13
  `withEnvRestored` workaround is gone. Three pins cover the contract, two of them
  red against the old helper.
- **Fixed (product)**: with the leak closed, the roster section of that test is
  genuinely empty under `LC_ALL=C`, so its whole output is the empty-roster
  pointer — which printed its em dash raw. The pointer now degrades to ASCII under
  a non-UTF-8 terminal or `--ascii`, the rule the panel and roster lines already
  followed (REQ-core-27). Under a UTF-8 locale its text is unchanged.
