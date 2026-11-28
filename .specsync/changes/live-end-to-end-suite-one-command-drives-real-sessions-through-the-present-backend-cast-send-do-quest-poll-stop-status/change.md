---
id: live-end-to-end-suite-one-command-drives-real-sessions-through-the-present-backend-cast-send-do-quest-poll-stop-status
state: implementing
type: feature
base_commit: 4d585ef8c50cb8f98f8f0f4d9a275f77ca34da3f
---

# Live end-to-end suite: one command drives real sessions through the present backend (cast, send, do quest, poll, stop, status, ledger verify), touching only sessions it started, safe on the real machine; every later plan item extends it

## Intent

live end-to-end suite: one command drives real sessions through the present backend (cast, send, do quest, poll, stop, status, ledger verify), touching only sessions it started, safe on the real machine; every later plan item extends it

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- ONE COMMAND (scripts/live-suite.sh) runs the whole suite and prints a pass/fail line per step; SAFE on the real machine: it derives unique run-tagged session names (tob-live-<runid>-*), creates its own disposable quest(s) and party file under TOB_QUESTS/TOB_PARTIES/TOB_CONFIG_HOME overrides pointing INSIDE a temp root so the user's real quests/parties/ledger are never touched; ledger writes go to the temp ledger; STEPS: (1) cast a party from a run-local tob.toml, (2) agent send to a seat and observe a settled done, (3) agent do quest on the disposable quest and see the settle, (4) advisor poll returns at least one honest verdict or honest timeout, (5) agent stop removes only its own run-tagged sessions (count-before/count-after naming them), (6) tob agent status renders the roster from the run config, (7) tob ledger verify passes on the temp ledger with the suite's own rows. Backend-agnostic: it uses whatever harness the run config names (herdr today; rune when it exists) so the same suite proves both backends. Non-zero exit on any step failure with the failing step named. A README section documents running it and reading it. The suite must pass once live on the real machine (Herdr + oMLX) as its acceptance evidence.

## No-spec Rationale

Not applicable
