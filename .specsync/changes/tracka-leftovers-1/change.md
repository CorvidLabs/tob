---
id: tracka-leftovers-1
state: verifying
type: feature
base_commit: 269f32a4242bbe25c4a67de83e465ac2fd0f8bdf
---

# TrackA-leftovers-1

## Intent

trackA-leftovers-1

## Affected Canonical Specs

- `core`
- `ci`

## Acceptance Criteria

- tob doctor with no -r targets the current directory; tob status shares the bounded scan contract via one TobKit implementation (Sources/TobKit/ProjectScan.swift: depth 4, 2000 entries, stderr truncation line, unit-tested); install.sh uses mktemp -d with a trap and never a fixed /tmp path; no /Users/tob literal remains in Sources/ comments; DEVELOPERS.md is HTTPS-only; Package.swift + README are machine-neutral; ci.yml header states both REQ-ci-1 phases; fledge.toml provides the pre-push lane SpecSync's push gate requires; swift test passes (256/0).

## No-spec Rationale

Not applicable
