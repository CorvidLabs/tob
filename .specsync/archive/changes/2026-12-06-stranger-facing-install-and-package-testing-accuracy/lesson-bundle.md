# Lesson bundle: stranger-facing-install-and-package-testing-accuracy

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Stranger-facing-install-and-package-testing-accuracy
- **Kind**: BugFix
- **Specs**: package
- **Paths**: README.md, specs/package/testing.md, specs/package/requirements.md
- **Acceptance**: the README install section states building from source works today and the curl install line works after the repository becomes public, with no claim that the repo is already public; specs/package/testing.md's manual QA and REQ-pkg-3 coverage line describe the real Package.swift: HTTPS exact pins and the in-repo RuneCore path package; specs/package/requirements.md is edited only through the delta plus the one-time Constraints-prose hand edit Leif's option-A ruling permits (recorded in context.md)

## Evidence

- Verification commit: `14778a93ca58261427162c647204085bffad7a2b`
- Base commit: `4a67c8c90f0566c639a02eab0cbe05334c098d87`
- Verified by: `specsync check --spec package`

## From the change's context.md

# Context

Grok's 2026-12-06 recheck of the private repo (relayed by Leif's dispatch): the
README claims "The repo is public" above a curl install line that works for
nobody else while the repo is private, and specs/package/testing.md's manual QA
expects six git@ SSH URLs and "no HTTPS endpoint hit", while Package.swift uses
HTTPS exact pins plus the in-repo RuneCore path package (added in #87,
cd3a455a). Leif ruled (2026-12-06, option A): amend REQ-pkg-3 through this
change — the in-repo path package is tob's own source, not an external
dependency — then align testing.md and the README install section.

Slice boundaries: no visibility flip, no history rewrite, no PR #99 touch, no
hand edits to requirements.md (the amendment goes through this change's delta).

## Ruling on the Constraints prose (2026-12-06)

qwen38-reviewer's ship review blocked on the module Constraints section
(specs/package/requirements.md:75-84): it still said "No local-path
dependencies, ever" and cited REQ-pkg-3, contradicting the amended
REQ-package-3. The delta grammar cannot reach Constraints prose in
requirements.md (SPEC SECTION targets the module .spec.md file; verified
against spec-sync's source and by experiment). Leif ruled option A: a one-time
hand edit of the Constraints prose as part of this change, recorded here. The
edit renames the REQ citations and scopes the no-local-path rule to external
dependencies, matching the amended requirement.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-package-3 | rg checks in testing.md's manual QA (updated lines match Package.swift); package module tests green | pass |
| REQ-package-2 | Package.swift read at the stranger-accuracy head: TobKit deps = five external products (AppState, Scribe, Plugin, Logging, ArgumentParser) + the RuneCore path package; TobKitTests deps = [TobKit, tob]; tob = TobKit only. REQ-package-2's evidence is this manifest read + specsync check, not the suite | pass |

The module Constraints prose was aligned under Leif's option-A ruling
(2026-12-06): no local-path external dependencies; REQ citations renamed.
Commands: swift test (suite) — 552 executed, 1 skipped, 0 failures, run at revision 670bd592 (no Swift source changed after it; the later commits touch only .specsync records and specs/package prose, so the result holds at head); specsync check — exit 0, 100% LOC coverage.

## Where these lessons go

- `specs/package/context.md`
