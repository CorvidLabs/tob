# Lesson bundle: release-0-4-1-version-bump-pins-agree

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Release-0-4-1-version-bump-pins-agree
- **Kind**: Feature
- **Specs**: core, package
- **Paths**: README.md, CHANGELOG.md, Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Tests/TobKitTests/TobCommandTests.swift, specs/core/requirements.md, specs/core/testing.md, specs/package/requirements.md, specs/package/testing.md
- **Acceptance**: Every version pin agrees on 0.4.1: tob --version prints 0.4.1, tob env prints TobKit v0.4.1, the CLI-version test passes against 0.4.1 with honest failure messages, specs/core/requirements.md and specs/package/requirements.md state 0.4.1, the testing checklists expect 0.4.1, README states 0.4.1, and CHANGELOG.md carries the 0.4.1 section. swift test green (412).

## Evidence

- Verification commit: `6cba831b0570285c1d36f2dd3476f59f35e72fb5`
- Base commit: `b128328043d210fc7947b675b95d6e1f46533c2d`
- Verified by: `specsync check --spec core --spec package`

## From the change's context.md

# Context

The 0.4.1 batch merged as #70 (every SpecSync change archived,
corvid-agent-reviewed, Leif's gates recorded) but the release commit b128328
bumped only TobKit.version, the CLI pin and the CHANGELOG. corvid-agent's
review of PR #71 found the other pins still saying 0.4.0: the spec
requirements/testing checklists (specs/core, specs/package), README, and the
test's failure messages. This change makes every pin agree on 0.4.1.

## From the change's testing.md

# Testing

- swift test: 412 tests, 0 failures (run at the bump commit).
- `rg -n '0\.4\.0' --glob '!CHANGELOG.md' --glob '!**/history/**' --glob
  '!agents/**' --glob '!herdr-templates/**'` returns no version pins (the
  changelog's historical section and history/ archives keep theirs).
- `tob --version` prints 0.4.1 (the CLI pin test asserts it).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-1 | `swift test --filter testCLIVersionLiteral` 0 failures — the pin and the failure messages say 0.4.1; `tob --version` prints 0.4.1 (commit in this change). |
| REQ-package-5 | `tob env` prints `TobKit v0.4.1` (TobKit.version = 0.4.1, same constant the CLI pin asserts); specs/package testing checklist updated to expect 0.4.1. |

## Where these lessons go

- `specs/core/context.md`
- `specs/package/context.md`
