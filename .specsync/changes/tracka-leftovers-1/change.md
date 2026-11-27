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

## Scope addition (r-56b re-scope)

During review the change gained: `Sources/TobKit/ProjectScan.swift` (the ONE
bounded-scan implementation now shared by `tob projects` and `tob status`,
with `Tests/TobKitTests/ProjectScanTests.swift` pinning depth-4/depth-5, the
entry cap's stderr truncation line, and custom marker sets) and `fledge.toml`
(`tasks.test` + `lanes.pre-push`, required by SpecSync's own `change pr`
push gate). Both are declared in affected_paths and in core's frontmatter
`files:` where applicable. r-56b findings 3/4/5 also fixed: no-args doctor
live run recorded, trailing newlines added, install.sh duplicate echo
removed, `let projects` in the status handler.
