---
id: release-0-3-1-prep
state: implementing
type: feature
base_commit: 58e6083e48d0c214e3404136a33af3ca2304ebad
---

# Release 0.3.1 prep

## Intent

release 0.3.1 prep

## Affected Canonical Specs

- `core`
- `image`
- `package`

## Acceptance Criteria

- specsync check (unscoped) exits 0 — the duplicate ownership of Sources/TobKit/TobKit.swift and Sources/tob/Tob.swift between core and image is gone; tob image with a non-subcommand argument (e.g. 'tob image statsu') fails with an unknown-subcommand usage error (exit 64) and never starts a generation; tob --version prints 0.3.1 and tob env reports TobKit v0.3.1; CHANGELOG.md and README.md state 0.3.1; swift test passes (121 tests, 0 failures) including the new regression tests; the legacy package requirement heading REQ-pkg-5 is renamed to REQ-package-5 (ID only, content via the delta)

## No-spec Rationale

Not applicable
