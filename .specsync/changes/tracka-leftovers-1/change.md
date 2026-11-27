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

- tob doctor with no -r targets the current directory; tob status shares the bounded scan contract (depth 4, 2000 entries, stderr truncation line); install.sh uses mktemp -d with a trap and never a fixed /tmp path; no /Users/tob literal remains in Sources/ comments; DEVELOPERS.md is HTTPS-only; Package.swift + README are machine-neutral; ci.yml header states both REQ-ci-1 phases; swift build and swift test pass.

## No-spec Rationale

Not applicable

## Scope addition (recorded during verification, r-56 round 2)

`fledge.toml` gains `tasks.test` (swift test) and `lanes.pre-push` (build,
doctor, test, test-pi). SpecSync's `change pr` push gate requires a
`pre-push` lane; without it the push failed with "Unknown lane 'pre-push'".
This is tooling wiring for the SDD lifecycle itself, additive, and verified
by the lane running (4 steps, 45.987s). Also: the bounded scan is now one
implementation in `Sources/TobKit/ProjectScan.swift` used by both `tob
projects` and `tob status` (r-56 finding 3); `specs/ci/ci.spec.md`'s H1
double-paste was fixed with the original Purpose sentence restored
(r-56 finding 1).
