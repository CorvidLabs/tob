# Plan

## Approach
Bump the single shared version constant (`TobKit.version`, already the one
source of truth) from 0.3.1 to 0.4.0, then make every surface that names the
release agree: the pinned equality test (renamed version-free), the spec
lines (core REQ-core-1, package REQ-package-5) and their testing checklists,
README's version line, and the CHANGELOG (0.4.0 release header over an empty
Unreleased, compare links updated).

## Out of scope
- The four merged changes themselves (#59–#62) — already on main.
- `changelog.d/` fragment folding (the repo's convention keeps fragments;
  folding them is a separate convention change).
- Fixture data in EvidenceLedgerTests that legitimately cites `tob/0.3.1`.

## Steps
1. Bump `Sources/TobKit/TobKit.swift` version to 0.4.0.
2. Rename the version pin test to a version-free name; keep the 0.3.1
   history docstrings with their original dates.
3. Update specs: core requirements + testing, package requirements + testing.
4. Update README's version line; add the CHANGELOG 0.4.0 header over an
   empty Unreleased and update compare links.
5. Run the full suite; record evidence; scoped review; finalize.

## Risks
- A missed 0.3.1 literal in specs or README — mitigated by a grep sweep over
  the specs/README/CHANGELOG before review.
- The compare links at the CHANGELOG bottom drifting — checked in step 4.

## Constraints consulted
- Repo AGENTS.md: never skip tags/releases; PRs only to main.
- Reviewer guidance on PR #63: a release gets its own SpecSync change (the
  0.3.1 precedent, `release-0-3-1-prep`).
