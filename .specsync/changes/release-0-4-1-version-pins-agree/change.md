---
id: release-0-4-1-version-pins-agree
state: verifying
type: feature
base_commit: 71e5cd9589b7a93a589c7814777b38a842d05aaf
---

# Release-0-4-1-version-pins-agree

## Intent

release-0-4-1-version-pins-agree

## Affected Canonical Specs

- `core`
- `package`

## Acceptance Criteria

- Every version pin agrees on 0.4.1: tob --version prints 0.4.1, tob env prints TobKit v0.4.1, the CLI-version test passes with honest 0.4.1 messages, specs/core and specs/package requirements + testing checklists state 0.4.1, README states 0.4.1, CHANGELOG carries the 0.4.1 section. The original requirement text (subcommand list, shared-constant rule, ACs) is preserved verbatim with only the version changed. swift test green (412).

## No-spec Rationale

Not applicable
