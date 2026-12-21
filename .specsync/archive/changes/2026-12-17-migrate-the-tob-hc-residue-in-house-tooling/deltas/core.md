## Modified

### REQUIREMENT REQ-core-40

Tob SHALL ship a live end-to-end suite runnable by one command
(`scripts/live-suite.sh`) that drives real agent sessions through whatever
harness the run configuration names, and SHALL be safe on the real machine by
deriving unique run-tagged session names (`tob-live-<runid>-*`) and redirecting
`TOB_QUESTS`, `TOB_PARTIES`, `TOB_CONFIG_HOME` and the ledger into a temporary
root so the user's real quests, parties and ledger are never touched. The
suite SHALL cover, at minimum: cast a party, send to a seat with an observed
settled turn, do a quest with a settle, an advisor poll returning honest
verdicts or honest timeouts, a stop that removes only its own run-tagged
sessions, a roster render, and a ledger verify over the temporary ledger. It
SHALL exit non-zero naming the failing step, and the same suite SHALL prove
each backend as backends are added (herdr today, rune when it exists).

Acceptance Criteria:
- One command runs all steps; each step prints a pass/fail line.
- The suite's temp-root overrides keep the real quests/parties/ledger untouched (test: run with a sentinel in the real paths' place and assert untouched).
- A stop removes only run-tagged sessions, named, with counts before/after.
- The herdr leg's before/after counts come from `tob agents --json` (the raw
  `hc` terminal list is retired, TOB-15, q-14-3).
- Poll steps report honest verdicts or honest timeouts, never invented ones.
- Non-zero exit names the failing step; README documents running and reading it.

## Added

- (none)

## Removed

- (none)
