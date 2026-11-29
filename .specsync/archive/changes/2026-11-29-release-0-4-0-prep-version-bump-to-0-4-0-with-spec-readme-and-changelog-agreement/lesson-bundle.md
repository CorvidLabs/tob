# Lesson bundle: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Release 0.4.0 prep: version bump to 0.4.0 with spec README and CHANGELOG agreement
- **Kind**: Feature
- **Specs**: core, package
- **Paths**: CHANGELOG.md, README.md, Sources/TobKit/Character.swift, Sources/TobKit/Council.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Tests/TobKitTests/AgentPartyCouncilTests.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/EvidenceLedgerTests.swift, Tests/TobKitTests/LiveSuiteSmokeTests.swift, Tests/TobKitTests/TobCommandTests.swift, Tests/TobKitTests/UsageXPTests.swift, specs/core/history/agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per.md, specs/core/history/live-end-to-end-suite-one-command-drives-real-sessions-through-the-present-backend-cast-send-do-quest-poll-stop-status.md, specs/core/history/release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement.md, specs/core/history/the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one.md, specs/core/history/xp-sources-1.md, specs/core/requirements.md, specs/core/testing.md, specs/package/history/release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement.md, specs/package/requirements.md, specs/package/testing.md, specs/quest/history/xp-sources-1.md, specs/quest/quest.spec.md
- **Acceptance**: TobKit.version and the tob --version literal are 0.4.0 and agree (pinned test renamed to a version-free name); specs (core, package), README and CHANGELOG name 0.4.0; the CHANGELOG carries a 0.4.0 release header over an empty Unreleased; the 0.3.1 test-history docstrings keep their original dates; suite green.

## Evidence

- Verification commit: `fd138151d4adb1f838007ec9b2145e8d00760b2d`
- Base commit: `f071e689fd8fad97a98c154c03f5e03a57d8492f`
- Verified by: `specsync check --spec core --spec package`

## From the change's context.md

# Context

Release 0.4.0 packages the four changes Leif approved for merge on
2026-11-29 (PRs #59–#62). The PR #63 review (corvid-agent) required the
release to move as a SpecSync change — the 0.3.1 precedent
(`release-0-3-1-prep`) — covering specs, README and CHANGELOG together with
the code bump.

## From the change's design.md

# Design

No design change: the version stays in the single shared constant
(`TobKit.version`, REQ-core-1's rule). The only structural choice is renaming
the pinning test to a version-free name so future bumps cannot leave a stale
name behind.

## From the change's testing.md

# Testing

Suite on this branch (`swift test`): Executed 371 tests, with 0 failures
(2026-11-29).

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-1 (version constant agreement, pinned 0.4.0) | `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease` (TobCommandTests) — `Tob.configuration.version == TobKit().version == TobKit.version == "0.4.0"` | pass |
| REQ-package-5 (executable + env report 0.4.0) | same pin test; `tob env` reads the shared constant (no second literal — grep sweep over Sources found none) | pass |

## How it was run

`swift test` after the bump; the renamed pin test is version-free so future
bumps change only the literals. Spec checklists (core testing.md, package
testing.md) updated to expect 0.4.0.

## Where these lessons go

- `specs/core/context.md`
- `specs/package/context.md`
