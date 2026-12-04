---
id: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
state: verifying
type: feature
base_commit: 526018a95ed5204e166e61a76169aeae2c08fd37
---

# Size and complexity lint gate: fail CI on file ceilings past 800 lines or cyclomatic complexity past 15, with the five known breaches allowlisted until the split batch lands

## Intent

size and complexity lint gate: fail CI on file ceilings past 800 lines or cyclomatic complexity past 15, with the five known breaches allowlisted until the split batch lands

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- python3 tools/lint_limits.py exits 0 on the repo as-is (five breaches allowlisted by name and pinned line count), exits non-zero on any breach not on the allowlist or past its pin, prints a removable-entry warning for an allowlisted file that shrank under 800, and the CI Archive+build+lint runs go green post-archive with the full suite still 484/0.

## No-spec Rationale

Not applicable
