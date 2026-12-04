---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: plan
---

# Plan

## Approach

Add a KNOWN_BREACHES allowlist to tools/lint_limits.py: a dict of file path to
pinned line count for the five known breaches. The gate fails on any breach not
in the dict; an allowlisted file whose line count shrank under 800 prints a
removable-entry warning; an allowlisted file that GREW past its pinned count
still fails (pinned counts never excuse silent growth).

## Out of scope

- Splitting the five files (the follow-up batch; entries die then).
- Function-level changes (zero breaches today).

## Steps

1. Edit tools/lint_limits.py: add the allowlist and the three verdict paths.
2. Run it locally: exit 0 on the repo; synthetic 801-line file fails; shrunk
   entry warns.
3. Push to PR #75; CI lint step green.

## Risks

- A stale pinned count could hide growth — mitigated by failing when a pinned
  file exceeds its pinned count.

## Constraints Consulted

- docs/DEVELOPERS.md ceilings as adopted on the size-complexity-limits branch
  (Leif: "Yes do it all", 2026-12-03).
- corvid-agent review of PR #75's first CI run (the lint step failed on the
  five pre-existing breaches — the run that motivated the allowlist).
- specsync workflow v2 artifact rules (this plan's five sections).
