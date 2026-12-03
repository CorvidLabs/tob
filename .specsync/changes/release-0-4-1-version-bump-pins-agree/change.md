---
id: release-0-4-1-version-bump-pins-agree
state: verifying
type: feature
base_commit: b128328043d210fc7947b675b95d6e1f46533c2d
---

# Release-0-4-1-version-bump-pins-agree

## Intent

release-0-4-1-version-bump-pins-agree

## Affected Canonical Specs

- `core`
- `package`

## Acceptance Criteria

- Every version pin agrees on 0.4.1: tob --version prints 0.4.1, tob env prints TobKit v0.4.1, the CLI-version test passes against 0.4.1 with honest failure messages, specs/core/requirements.md and specs/package/requirements.md state 0.4.1, the testing checklists expect 0.4.1, README states 0.4.1, and CHANGELOG.md carries the 0.4.1 section. swift test green (412).

## No-spec Rationale

Not applicable
