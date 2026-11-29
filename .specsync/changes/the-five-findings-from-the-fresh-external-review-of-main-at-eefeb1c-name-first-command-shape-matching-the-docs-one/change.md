---
id: the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one
state: verifying
type: bug_fix
base_commit: eefeb1c1e83c68d34d7d09c120c145dfef432a07
---

# The five findings from the fresh external review of main at eefeb1c: name-first command shape matching the docs; one session-lookup function for the poll (no template-name adoption); poll verdict = the reply to this turn; roster-first agent status on a fresh machine; panel verifies the ledger and docs call the head file a tripwire

## Intent

the five findings from the fresh external review of main at eefeb1c: name-first command shape matching the docs; one session-lookup function for the poll (no template-name adoption); poll verdict = the reply to this turn; roster-first agent status on a fresh machine; panel verifies the ledger and docs call the head file a tripwire

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- F1 NAME-FIRST SHAPE: the documented shape parses: 'tob agent <name> send <text>', 'tob agent <name> stop', 'tob agent <name> do quest <id>', 'tob agent <name> status' all work with a test invoking each name-first; the verb-first forms are refused with a usage line naming the documented shape; the README/help show one shape only. F2 ONE LOOKUP: the poll resolves a seat's session through ONE function that matches the tob-owned spawn name (tob-<seat>) and never a template name; a hand-launched terminal with a colliding template is not adopted (test); a seat without its tob- session is spawned, never hijacked (test). F3 VERDICT EXTRACTION: a poll verdict is the reply to THIS convening turn, not the first line of the whole transcript (test with a transcript whose first line is not the verdict); a session whose reply turn cannot be identified honestly reports no verdict. F4 ROSTER FIRST: on a fresh machine (empty HOME, no default scorecard, no ledger), 'tob agent status' prints the roster and exits 0; the default scorecard is loaded only after the roster resolves and a missing one is an empty state, not an error (test with isolated HOME). F5 PANEL VERIFIES: the panel runs the same verify the ledger command runs and shows an honest unverified/verified marker; the README and help describe the head file as a tripwire beside the ledger (same access), never as an anchor an agent cannot rewrite. EVERY fix carries the real command and its real output from a real backend in the PR description.

## No-spec Rationale

Not applicable
