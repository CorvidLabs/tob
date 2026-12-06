---
id: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home
state: verifying
type: bug_fix
base_commit: d82430a7bec8ab44023b8b7b3db270785cd837b6
---

# Harness run honors the TOB_SEATS seats-file override and the providers file resolves from home

## Intent

harness run honors the TOB_SEATS seats-file override and the providers file resolves from home

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- seats-file override resolves through the config home providers table; unknown providers refuse; onboard writes and never overwrites providers.toml

## No-spec Rationale

Not applicable
