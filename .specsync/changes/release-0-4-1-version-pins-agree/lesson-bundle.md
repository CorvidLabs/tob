# Lesson bundle: release-0-4-1-version-pins-agree

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Release-0-4-1-version-pins-agree
- **Kind**: Feature
- **Specs**: core, package
- **Paths**: README.md, Sources/TobKit/TobKit.swift, Tests/TobKitTests/TobCommandTests.swift, specs/core/requirements.md, specs/core/testing.md, specs/package/requirements.md, specs/package/testing.md, CHANGELOG.md
- **Acceptance**: Every version pin agrees on 0.4.1: tob --version prints 0.4.1, tob env prints TobKit v0.4.1, the CLI-version test passes with honest 0.4.1 messages, specs/core and specs/package requirements + testing checklists state 0.4.1, README states 0.4.1, CHANGELOG carries the 0.4.1 section. The original requirement text (subcommand list, shared-constant rule, ACs) is preserved verbatim with only the version changed. swift test green (412).

## Evidence

- Verification commit: `94ec4419935326b0e40612a7e6040e994ce07af9`
- Base commit: `71e5cd9589b7a93a589c7814777b38a842d05aaf`
- Verified by: `specsync check --spec core --spec package`

## From the change's context.md

# Context

The 0.4.1 batch merged as #70 (corvid-agent-reviewed, all gates recorded) and
the release commit b128328 bumped TobKit.version + the CHANGELOG. corvid-agent's
review of PR #71 found the remaining pins still saying 0.4.0; its #72 review of
the first pins PR found the deltas had replaced whole requirement paragraphs.
This change changes ONLY the version strings: the original requirement text
(subcommand list, shared-constant rule, ACs) is preserved verbatim. The two
stale TobKit v0.2.0 pins (astra's 0.4.1 fast-follow) come along.

## From the change's testing.md

# Testing

- swift test: 412 tests, 0 failures.
- `rg -n '0\.4\.0' --glob '!CHANGELOG.md' --glob '!**/history/**' --glob
  '!agents/**' --glob '!herdr-templates/**'` returns no version pins.
- `tob --version` prints 0.4.1; `tob env` prints `TobKit v0.4.1`.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-1 | `swift test --filter testCLIVersionLiteral` 0 failures — the pin and the failure messages say 0.4.1; the subcommand list and shared-constant rule preserved verbatim. |
| REQ-package-5 | TobKit.version = 0.4.1 (the shared constant REQ-package-5 names); `tob env` prints `TobKit v0.4.1`; the testing checklist expects 0.4.1. |

## Where these lessons go

- `specs/core/context.md`
- `specs/package/context.md`
